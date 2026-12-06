// Service times shown in the hero and on the "Plan a visit" card.
// While the list is empty the card asks visitors to call or message for times.
const SERVICE_TIMES = [
  { day: "Sunday", time: "3:00 PM", label: "Church Service" },
  { day: "Saturday", time: "5:00 PM", label: "Bible Study" },
  { day: "Tuesday", time: "7:00 PM", label: "Prayer Night" },
];

const CHURCH_EMAIL = "RevivalChurchofIndy@gmail.com";

function renderHeroTimes() {
  const list = document.getElementById("hero-times");
  if (!list || SERVICE_TIMES.length === 0) return;
  for (const s of SERVICE_TIMES) {
    const li = document.createElement("li");
    const label = document.createElement("strong");
    label.textContent = s.label;
    const when = document.createElement("span");
    when.textContent = `${s.day}s · ${s.time}`;
    li.append(label, when);
    list.append(li);
  }
  list.hidden = false;
}

function renderServiceTimes() {
  const list = document.getElementById("service-times");
  const note = document.getElementById("times-note");
  if (!list || !note) return;

  if (SERVICE_TIMES.length === 0) {
    list.hidden = true;
    note.innerHTML =
      'Call <a href="tel:+13175185087">(317) 518-5087</a> or message us on ' +
      '<a href="https://www.facebook.com/revivalchurchofindy/" target="_blank" rel="noopener">Facebook</a> ' +
      "for this week's service times.";
    return;
  }

  for (const s of SERVICE_TIMES) {
    const li = document.createElement("li");
    const day = document.createElement("span");
    day.textContent = s.day;
    const detail = document.createElement("span");
    detail.textContent = s.label ? `${s.time} · ${s.label}` : s.time;
    li.append(day, detail);
    list.append(li);
  }
  note.textContent = "Everyone is welcome.";
}

function setupNav() {
  const toggle = document.querySelector(".nav-toggle");
  const links = document.getElementById("nav-links");
  if (!toggle || !links) return;

  const close = () => {
    links.classList.remove("open");
    toggle.setAttribute("aria-expanded", "false");
  };
  toggle.addEventListener("click", () => {
    const open = links.classList.toggle("open");
    toggle.setAttribute("aria-expanded", String(open));
  });
  links.addEventListener("click", (e) => {
    if (e.target.closest("a")) close();
  });

  const header = document.querySelector(".site-header");
  const onScroll = () => header.classList.toggle("scrolled", window.scrollY > 10);
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();
}

function setupPrayerForm() {
  const form = document.getElementById("prayer-form");
  if (!form) return;
  form.addEventListener("submit", (e) => {
    e.preventDefault();
    const data = new FormData(form);
    const name = String(data.get("name") || "").trim();
    const email = String(data.get("email") || "").trim();
    const message = String(data.get("message") || "").trim();
    const subject = `Website message from ${name}`;
    const body = `${message}\n\n— ${name}${email ? ` (${email})` : ""}`;
    window.location.href =
      `mailto:${CHURCH_EMAIL}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
  });
}

function setupReveal() {
  if (!("IntersectionObserver" in window)) return;
  const items = document.querySelectorAll(".section h2, .card, .pillars li, .contact");
  const io = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          entry.target.classList.add("visible");
          io.unobserve(entry.target);
        }
      }
    },
    { threshold: 0.15 }
  );
  items.forEach((el) => {
    el.classList.add("reveal");
    io.observe(el);
  });
}

document.getElementById("year").textContent = new Date().getFullYear();
renderHeroTimes();
renderServiceTimes();
setupNav();
setupPrayerForm();
setupReveal();
