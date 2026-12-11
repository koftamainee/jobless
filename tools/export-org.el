;;; export-org.el --- Export site content with Org -*- lexical-binding: t; -*-

(require 'json)
(require 'ox-html)

(defun jobless-org-headline (headline contents info)
  "Render HEADLINE and CONTENTS without Org's section wrappers."
  (let* ((level (min 6 (org-element-property :level headline)))
         (id (org-element-property :CUSTOM_ID headline))
         (attributes (if id (format " id=\"%s\"" (org-html-encode-plain-text id)) "")))
    (format "<h%d%s>%s</h%d>\n%s"
            level attributes
            (org-export-data (org-element-property :title headline) info)
            level (or contents ""))))

(defun jobless-org-src-block (block _contents _info)
  "Render BLOCK as code for the site's existing styles."
  (format "<pre><code>%s</code></pre>\n"
          (org-html-encode-plain-text
           (car (org-export-unravel-code block)))))

(defun jobless-org-section (_section contents _info)
  "Keep CONTENTS in the hand-authored HTML containers."
  contents)

(org-export-define-derived-backend 'jobless-html 'html
  :translate-alist '((headline . jobless-org-headline)
                     (section . jobless-org-section)
                     (src-block . jobless-org-src-block)))

(defun jobless-org-export-file (file)
  "Export the Org body in FILE to an HTML fragment."
  (let ((file (expand-file-name file)))
    (with-temp-buffer
      (setq default-directory (file-name-directory file)
            buffer-file-name file)
      (insert-file-contents file)
      (let ((org-export-use-babel nil)
            (org-html-htmlize-output-type nil))
        (delay-mode-hooks (org-mode))
        (org-export-as 'jobless-html nil nil t
                       '(:with-toc nil :section-numbers nil :with-title nil
                         :headline-levels 6 :html-doctype "html5"
                         :html-html5-fancy t))))))

;; Emit one JSON array so Python can pair the fragments with the input paths.
(let ((files command-line-args-left)
      (coding-system-for-write 'utf-8-unix))
  (setq command-line-args-left nil)
  (princ (json-encode (vconcat (mapcar #'jobless-org-export-file files)))))
