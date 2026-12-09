const carousel = document.querySelector(".photo-carousel");
const slides = carousel.querySelector(".photo-slides");
const photoFolder = new URL("media/pictures/", document.baseURI);
const imageExtension = /\.(avif|gif|jpe?g|png|webp)$/i;

function photoURLs(names) {
  return names
    .map(name => new URL(name, photoFolder))
    .filter(url => new URL("./", url).href === photoFolder.href && imageExtension.test(url.pathname))
    .map(url => url.origin + url.pathname);
}

async function discoverPhotos() {
  try {
    const response = await fetch(photoFolder, { cache: "no-cache" });
    if (response.ok) {
      const listing = new DOMParser().parseFromString(await response.text(), "text/html");
      const urls = photoURLs(Array.from(listing.links, link => link.getAttribute("href")));
      if (urls.length) return urls;
    }
  } catch {
    // Static hosts may disable directory listings.
  }

  try {
    const response = await fetch(new URL("photos.json", photoFolder), { cache: "no-cache" });
    if (response.ok) return photoURLs(await response.json());
  } catch {
    // Keep the photos already in the HTML if discovery is unavailable.
  }
  return [];
}

async function startCarousel() {
  const photosByURL = new Map(Array.from(slides.children, photo => [photo.src, photo]));
  const discovered = await discoverPhotos();
  const urls = discovered.length ? [...new Set(discovered)] : [...photosByURL.keys()];
  const photos = urls.map(url => {
    if (photosByURL.has(url)) return photosByURL.get(url);
    const photo = new Image();
    photo.src = url;
    photo.alt = "Photograph from my gallery";
    return photo;
  });

  for (let i = photos.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [photos[i], photos[j]] = [photos[j], photos[i]];
  }
  slides.replaceChildren(...photos);

  const track = document.createElement("div");
  track.className = "photo-track";
  slides.before(track);
  track.append(slides);

  const repeat = slides.cloneNode(true);
  repeat.setAttribute("aria-hidden", "true");
  track.append(repeat);

  const resize = new ResizeObserver(() => {
    const width = slides.clientWidth;
    carousel.classList.toggle("is-scrolling", width > carousel.clientWidth);
    carousel.style.setProperty("--photo-duration", `${width / 60}s`);
  });
  resize.observe(carousel);
  resize.observe(slides);
}

startCarousel();
