;;; export-org.el --- Export site content with Org -*- lexical-binding: t; -*-
;;
;; Copyright (C) 2026 koftamainee
;;
;; Author: koftamainee <dev@koftamainee.ru>
;; Maintainer: koftamainee <dev@koftamainee.ru>
;; Created: December 11, 2026
;; Modified: December 12, 2026
;; Version: 0.0.3
;; Keywords: hypermedia, tools
;; Homepage: https://github.com/koftamainee/jobless
;; Package-Requires: ((emacs "26.1"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Export Org files in batch mode as a JSON array containing their
;; plain-text titles, HTML titles, and HTML bodies.  Use Pygments
;; for source blocks when the pygmentize executable is available.
;;
;;; History:
;;
;; 0.0.1 (2026-12-11)
;;   Added batch export of Org bodies as HTML fragments in JSON.
;; 0.0.2 (2026-12-11)
;;   Added plain-text and HTML titles to JSON records, adjusted blog
;;   heading levels, and added optional Pygments highlighting.
;; 0.0.3 (2026-12-12)
;;   Made Org-generated references deterministic.
;;
;;; Code:

(require 'cl-lib)
(require 'json)
(require 'ox-html)
(require 'ox-ascii)
(require 'subr-x)

(defun jobless-org-headline (headline contents info)
  "Render HEADLINE and CONTENTS without Org's section wrappers."
  (let* ((level (min 6 (+ (org-element-property :level headline)
                          (1- (plist-get info :html-toplevel-hlevel)))))
         (id (org-element-property :CUSTOM_ID headline))
         (attributes (if id (format " id=\"%s\"" (org-html-encode-plain-text id)) "")))
    (format "<h%d%s>%s</h%d>\n%s"
            level attributes
            (org-export-data (org-element-property :title headline) info)
            level (or contents ""))))

(defun jobless-org-highlight (code language)
  "Return Pygments HTML for CODE in LANGUAGE when available."
  (when-let* ((program (and language (executable-find "pygmentize"))))
    (with-temp-buffer
      (insert code)
      (let ((coding-system-for-read 'utf-8-unix)
            (coding-system-for-write 'utf-8-unix))
        (when (equal 0 (call-process-region
                        (point-min) (point-max) program t (list t nil) nil
                        "-l" language "-f" "html"
                        "-O" "nowrap=True,classprefix=syntax-,stripnl=False"))
          (string-remove-suffix "\n" (buffer-string)))))))

(defun jobless-org-highlight-mdl (code)
  "Return highlighted HTML for MDL CODE."
  (let ((position 0)
        (length (length code))
        (tokens nil))
    (while (< position length)
      (let* ((start position)
             (character (aref code position))
             (class
              (cond
               ((memq character '(?\s ?\t ?\r ?\n))
                (while (and (< position length)
                            (memq (aref code position) '(?\s ?\t ?\r ?\n)))
                  (setq position (1+ position)))
                "w")
               ((= character ?#)
                (setq position (or (string-match "\\n" code position) length))
                "c1")
               ((memq character '(?\" ?`))
                (let ((terminator character))
                  (setq position (1+ position))
                  (while (and (< position length)
                              (/= (aref code position) terminator)
                              (or (= terminator ?`) (/= (aref code position) ?\n)))
                    (when (and (= terminator ?\") (= (aref code position) ?\\)
                               (< (1+ position) length))
                      (setq position (1+ position)))
                    (setq position (1+ position)))
                  (when (and (< position length) (= (aref code position) terminator))
                    (setq position (1+ position)))
                  "s2"))
               ((memq character '(?{ ?} ?\[ ?\]))
                (setq position (1+ position))
                "p")
               ((and (>= character ?0) (<= character ?9))
                (while (and (< position length)
                            (string-match-p "[0-9.eE+-]" (char-to-string (aref code position))))
                  (setq position (1+ position)))
                "m")
               (t
                (while (and (< position length)
                            (not (memq (aref code position)
                                       '(?\s ?\t ?\r ?\n ?{ ?} ?\[ ?\] ?\" ?` ?#))))
                  (setq position (1+ position)))
                (let ((word (substring code start position)))
                  (if (member word '("true" "false")) "kc" "nv"))))))
        (unless class (setq position (max (1+ start) position)))
        (when class
          (push (format "<span class=\"syntax-%s\">%s</span>"
                        class (org-html-encode-plain-text (substring code start position)))
                tokens))))
    (apply #'concat (nreverse tokens))))

(defun jobless-org-src-block (block _contents _info)
  "Render BLOCK as code for the site's existing styles."
  (let ((code (car (org-export-unravel-code block)))
        (language (org-element-property :language block)))
    (format "<pre><code>%s</code></pre>\n"
            (or (and (equal language "mdl") (jobless-org-highlight-mdl code))
                (jobless-org-highlight code language)
                (org-html-encode-plain-text code)))))

(defun jobless-org-section (_section contents _info)
  "Keep CONTENTS in the hand-authored HTML containers."
  contents)

(org-export-define-derived-backend 'jobless-html 'html
  :translate-alist '((headline . jobless-org-headline)
                     (section . jobless-org-section)
                     (src-block . jobless-org-src-block)))

(defun jobless-org-export-file (file)
  "Export the Org title and body in FILE."
  (let ((file (expand-file-name file)))
    (with-temp-buffer
      (setq default-directory (file-name-directory file)
            buffer-file-name file)
      (insert-file-contents file)
      (let ((org-export-use-babel nil)
            (org-html-htmlize-output-type nil))
        (delay-mode-hooks (org-mode))
        (let* ((blog-directory (expand-file-name "content/blog/" command-line-default-directory))
               (top-level (if (file-in-directory-p file blog-directory) 2 1))
               (options (list :with-toc nil :section-numbers nil :with-title nil
                              :headline-levels 6 :html-doctype "html5"
                              :html-html5-fancy t :html-toplevel-hlevel top-level))
               (html-info (org-export-get-environment 'jobless-html nil options))
               (ascii-info (org-export-get-environment
                            'ascii nil '(:ascii-verbatim-format "%s")))
               (title (plist-get html-info :title)))
          ;; Org normally chooses random references for figures and link targets.
          (let ((next-reference 0))
            (cl-letf (((symbol-function 'org-export-new-reference)
                       (lambda (references)
                         (while (rassq (cl-incf next-reference) references))
                         next-reference)))
              `((title . ,(org-export-data-with-backend title 'ascii ascii-info))
                (titleHTML . ,(org-export-data-with-backend title 'jobless-html html-info))
                (body . ,(org-export-as 'jobless-html nil nil t options))))))))))

;; Emit one JSON array in the same order as the input paths.
(let ((files command-line-args-left)
      (coding-system-for-write 'utf-8-unix))
  (setq command-line-args-left nil)
  (princ (json-encode (vconcat (mapcar #'jobless-org-export-file files)))))

(provide 'export-org)
;;; export-org.el ends here
