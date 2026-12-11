const backToTop = document.querySelector(".back-to-top");

function updateBackToTop() {
  const visible = window.scrollY >= 160;
  backToTop.classList.toggle("is-visible", visible);
  backToTop.inert = !visible;
}

window.addEventListener("scroll", updateBackToTop, { passive: true });
window.addEventListener("pageshow", updateBackToTop);
updateBackToTop();

backToTop.addEventListener("click", () => {
  if (document.activeElement === backToTop) {
    document.querySelector(".site-header .name").focus({ preventScroll: true });
  }
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  window.scrollTo({ top: 0, behavior: reduceMotion ? "instant" : "smooth" });
});
