// ---------- Sea Sense for schools (William, 24 Dec 2026) ----------
// Tide School's Sea Sense programme inside the app: what it is, and a short form for adults to register interest on behalf
// of a school. The totals per school show funders the demand. PREVIEW ONLY with ?schools=1 until William says it can go live:
// SCHOOL_FORM is empty, so nothing is sent or stored.
// Not in the app: names of schools already in the programme, sponsors, or anyone's contact details (they stay in William's sheets).
window.SeaSense = (() => {
  // Google Form ids (public form id + entry ids), the same free method as the beta feedback. Empty = sample, nothing is sent.
  const SCHOOL_FORM = { form: "", who: "", school: "", town: "", email: "", why: "" };
  // Must match the form's choices word for word, or Google drops the answer.
  const WHO = ["Parent or carer", "School staff", "Headteacher", "Governor or PTA", "Someone else"];
  const STAFF = ["School staff", "Headteacher"];
  const LINK = "https://tidalcompass.github.io/tidal-compass-deal/?schools=1";
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
  const HERO = `<header class="ss-top"><svg class="ss-sea" viewBox="0 0 400 150" preserveAspectRatio="none" aria-hidden="true">
    <path fill="#1C5A93" d="M0 58q50-26 100 0t100 0 100 0 100 0v92H0z"/><path fill="#3D93C4" d="M0 88q40-20 80 0t80 0 80 0 80 0 80 0v62H0z"/>
    <path fill="#9FE4FF" d="M0 116q50-16 100 0t100 0 100 0 100 0v34H0z"/><path fill="#fff" d="M0 134q40-10 80 0t80 0 80 0 80 0 80 0v16H0z"/></svg>
    <h1 id="schoolsTitle">Sea Sense for schools</h1><p>A free day that teaches children how the sea works</p></header>`;
  const INTRO = `
    <section><p>A trained local coach comes into school and teaches the children about <b>tides</b>, <b>tidal streams</b>, <b>wind</b>, <b>waves</b> and <b>rip currents</b>. It takes place in the hall or playground, so no child goes in the water.</p></section>
    <section><h2>What each school gets</h2><ul class="ss-list">
      <li><b>A Sea Sense Day</b> with a local coach</li>
      <li><b>The Book of Tides</b>, a digital copy for every family</li>
      <li><b>A Sea Sense pack</b> before each of the six school holidays for a year</li>
      <li class="new"><b>3D Beach Forecast</b>, the full iPhone app, free for every family for a year</li></ul></section>
    <section><h2>How it works</h2><ol class="ss-steps">
      <li><b>You register a school.</b> Anyone can: parents, carers, teachers or neighbours.</li>
      <li><b>We show funders the demand.</b> Local sponsors and grants pay, so it's free for the school.</li>
      <li><b>We contact the school</b> to agree a date once the funding is in place.</li></ol></section>`;
  const PRIVACY = `<details class="ss-priv"><summary>How your details are used</summary>
    <p>Tide School CIC runs Sea Sense and holds what you send, in Google Forms. It's used only to arrange Sea Sense and to show funders how many people want it at each school. Funders see school names and totals, never your name or email address.</p>
    <p>To see or delete your details, email <a href="mailto:enquiries@tidalcompass.com">enquiries@tidalcompass.com</a>.</p></details>`;
  const form = (school, town) => `<section class="ss-form" id="ssForm"><h2>Register a school</h2>
    <p class="fb-label" id="ssWhoL">I'm a</p><div class="fb-topics" role="group" aria-labelledby="ssWhoL" id="ssWho">${WHO.map(w => `<button type="button" aria-pressed="false">${w}</button>`).join("")}</div>
    <label class="fb-label" for="ssSchool">School</label><input id="ssSchool" type="text" maxlength="120" autocomplete="off" autocapitalize="words" value="${esc(school)}">
    <label class="fb-label" for="ssTown">Town or village</label><input id="ssTown" type="text" maxlength="80" autocomplete="off" autocapitalize="words" value="${esc(town)}">
    <label class="fb-label" for="ssEmail" id="ssEmailL"></label><input id="ssEmail" type="email" maxlength="200" autocomplete="email" inputmode="email">
    <label class="fb-label" for="ssWhy">Why would it help your school? (optional)</label><textarea id="ssWhy" rows="3" maxlength="600" aria-describedby="ssWhyN"></textarea>
    <p class="ss-note" id="ssWhyN">We may quote this to funders without your name. Please don't name any children.</p>
    <label class="rev-check"><input type="checkbox" id="ssAdult"> I'm 18 or over</label>
    <p class="fb-msg" id="ssMsg" role="alert"></p>
    <button type="button" class="primary" id="ssSend">Register interest</button>
    <p class="ss-note">This doesn't book a day or commit the school to anything.</p>${PRIVACY}</section>`;
  async function send(a) {
    if (!SCHOOL_FORM.form) return false;   // sample: nothing leaves the phone
    const body = new URLSearchParams();
    for (const [k, v] of Object.entries(a)) if (SCHOOL_FORM[k] && v) body.append(SCHOOL_FORM[k], v);
    // Google Forms' reply can't be read from a web page; a network failure still throws.
    await fetch(`https://docs.google.com/forms/d/e/${SCHOOL_FORM.form}/formResponse`, { method: "POST", mode: "no-cors", credentials: "omit", body });
    return true;
  }
  const shareUrl = a => `${LINK}&school=${encodeURIComponent(a.school)}&town=${encodeURIComponent(a.town)}`;
  function thanks(root, a, sent) {
    const text = `I've registered ${a.school} for a free Sea Sense Day, where a local coach teaches the children how the sea works. The more of us who register, the stronger the case for funding. It takes a minute:`;
    root.querySelector("#ssForm").innerHTML = `<h2 tabindex="-1" id="ssDone">Thank you</h2>
      <p>${sent ? "" : "<b>Sample: nothing was sent.</b> "}You've registered interest for <b>${esc(a.school)}</b>, ${esc(a.town)}.</p>
      <p><b>Every person who registers makes the case stronger.</b> Could you ask other parents and teachers to add their names?</p>
      <button type="button" class="primary" id="ssShare">Share with your school community</button>
      <p class="fb-msg" id="ssShareMsg" role="status"></p>
      <button type="button" class="learn-more" id="ssAgain">Register another school</button>`;
    root.querySelector("#ssShare").addEventListener("click", async () => {
      const msg = root.querySelector("#ssShareMsg"), url = shareUrl(a);
      if (navigator.share) { try { await navigator.share({ text, url }); return; } catch (e) { if (e.name === "AbortError") return; } }
      try { await navigator.clipboard.writeText(`${text} ${url}`); msg.textContent = "Message copied. Paste it into your school's group chat."; }
      catch { msg.textContent = `Copy this link: ${url}`; }
    });
    root.querySelector("#ssAgain").addEventListener("click", () => { root.querySelector("#ssForm").outerHTML = form("", ""); wire(root); root.querySelector("#ssForm").scrollIntoView(); });
    root.querySelector("#ssForm").scrollIntoView({ block: "start" }); root.querySelector("#ssDone").focus({ preventScroll: true });
  }
  function wire(root) {
    const $ = id => root.querySelector("#" + id), who = () => $("ssWho").querySelector('[aria-pressed="true"]')?.textContent || "";
    const label = () => { $("ssEmailL").textContent = STAFF.includes(who()) ? "School email, so we can contact you" : "Email, if you'd like to hear what happens (optional)"; };
    label();
    $("ssWho").querySelectorAll("button").forEach(b => b.addEventListener("click", () => { $("ssWho").querySelectorAll("button").forEach(x => x.setAttribute("aria-pressed", x === b)); label(); }));
    $("ssSend").addEventListener("click", async () => {
      const a = { who: who(), school: $("ssSchool").value.trim(), town: $("ssTown").value.trim(), email: $("ssEmail").value.trim(), why: $("ssWhy").value.trim() };
      const bad = !a.who ? ["ssWho", "Please choose who you are."] : !a.school ? ["ssSchool", "Please add the school's name."] : !a.town ? ["ssTown", "Please add the town or village."]
        : STAFF.includes(a.who) && !a.email ? ["ssEmail", "Please add your school email so we can contact you."] : a.email && !$("ssEmail").checkValidity() ? ["ssEmail", "Please check the email address."]
        : !$("ssAdult").checked ? ["ssAdult", "This form is for adults. Please tick the box if you're 18 or over."] : null;
      if (bad) { $("ssMsg").textContent = bad[1]; ($(bad[0]).matches("div") ? $(bad[0]).querySelector("button") : $(bad[0])).focus(); return; }
      $("ssSend").disabled = true; $("ssMsg").textContent = "Sending…";
      try { thanks(root, a, await send(a)); } catch { $("ssMsg").textContent = "Couldn't send. Check your signal and try again."; $("ssSend").disabled = false; }
    });
  }
  // back: HTML for the strip on top (the app passes its own); from: { school, town } from a shared link.
  function render(root, { back = "", school = "", town = "" } = {}) {
    root.innerHTML = back + `<article class="ss">${HERO}${INTRO}${form(school, town)}</article>`; wire(root);
  }
  return { render };
})();
