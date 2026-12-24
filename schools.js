// ---------- Sea Sense for schools (William, 24 Dec 2026) ----------
// Tide School's Sea Sense programme inside the app: what it is, and a short form to register interest on behalf
// of a school. The totals per school show funders the demand. LIVE since 24 Dec 2026 (William).
// Answers go to a Google Form and private Sheet in William's account. Empty SCHOOL_FORM.form = sample, nothing is sent.
// Not in the app: names of schools already in the programme, sponsors, or anyone's contact details (they stay in William's sheets).
window.SeaSense = (() => {
  // Google Form ids (public form id + entry ids), the same free method as the beta feedback. Empty = sample, nothing is sent.
  const SCHOOL_FORM = { form: "1FAIpQLSc92Khghe6Kb1l10ayXbYdWrfow1eHtu5Eke7_LZ06QBb2neQ", who: "entry.1281159529", school: "entry.1354822166", town: "entry.573168574", contact: "entry.1089680147", comments: "entry.1394405476" };
  // Saved as plain text; the answers sheet counts "School staff" separately, so keep that wording.
  const WHO = ["Parent or carer", "Student", "School staff", "Someone else"], STAFF = "School staff", STUDENT = "Student";
  const LINK = "https://tidalcompass.github.io/tidal-compass-deal/?schools";
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
  // Three parts, in William's order (24 Dec 2026): the problem and what Sea Sense does (his words), how it works, the form.
  // Figure (William, 24 Dec 2026): the RNLI says "aided", which includes first aid and lost children, so the page says helped, not rescued. Update it yearly.
  // Three quick steps (William, 24 Dec 2026): people aren't taught (white), how many need help (yellow number), what we do about it (yellow block).
  // "Can help prevent": the RNLI gives no figure for how many of these are avoidable, so the page doesn't say "most".
  const PROBLEM = `<header class="ss-top"><h1 id="schoolsTitle">Most of us are never taught how the sea works</h1>
    <p class="ss-fig"><b>36,213</b> people needed help from <a href="https://rnli.org/support-us/how-your-support-helps/the-difference-you-make" target="_blank" rel="noopener" aria-label="RNLI lifeguards (source: RNLI website)">RNLI lifeguards</a> on our beaches in 2025.</p>
    <p class="ss-turn">Education can help prevent this.</p>
    <svg class="ss-sea" viewBox="0 0 400 90" preserveAspectRatio="none" aria-hidden="true"><path fill="#1C5A93" d="M0 24q50-24 100 0t100 0 100 0 100 0v66H0z"/><path fill="#3D93C4" d="M0 48q40-18 80 0t80 0 80 0 80 0 80 0v42H0z"/><path fill="#FFD700" d="M0 70q50-14 100 0t100 0 100 0 100 0v20H0z"/></svg></header>
    <section class="ss-fix"><h2>That's why we teach Sea&nbsp;Sense in schools</h2>
    <p>Children learn to read the sea and stay safe. It's free for schools.</p>
    <button type="button" class="ss-go" id="ssGo">Sign up a school</button></section>`;
  // From the Sea Sense Feedback Form, 26 Apr to 14 Oct 2026: 21 answers, less William's own = 20 school staff, 19 "Excellent" (95%).
  // It's staff, not schools (13 of 14 schools). Quotes are word for word, from people who gave one for sharing; role only, no names or schools.
  const QUOTES = [["This was essential learning for children living in a community by the sea.", "Headteacher"],
    ["The assembly and workshop were fantastic for our pupils. They were really engaging and taught them crucial information.", "Headteacher"],
    ["Gave children valuable knowledge they need to keep safe.", "Year 6 teacher"]];
  const PROOF = `<section class="ss-proof"><h2>What schools say</h2>
    <p class="ss-pct"><b>95%</b> of school staff rated Sea Sense excellent</p>
    ${QUOTES.map(([q, who]) => `<figure><blockquote>“${q}”</blockquote><figcaption>${who}</figcaption></figure>`).join("")}</section>`;
  // Cut from William's coach training videos, the assembly (tide wave) and Workshop Parts 1 to 3 (moon, winds, waves and rips), sped up. Drawn figures, no sound; the subtitles are part of the picture.
  // Raise ?v= when the video changes, or phones keep showing the old one.
  const VIDEO = `<video class="ss-video" src="schools/workshop.mp4?v=3" poster="schools/workshop.jpg?v=3" width="900" height="760" muted loop playsinline preload="none" tabindex="0" aria-label="Animation of four demonstrations, with captions. The tide wave: We teach students that the tide is a wave that travels along the coast. This way they know when it's coming in, so they don't get cut off by the tide. The moon: We show them how the Moon makes some tides bigger than others. Bigger tides bring stronger currents, so they learn when to take extra care. The winds: We teach them which winds blow to the beach, and which blow out to sea. Offshore winds can carry a paddleboard out to sea, even when it looks calm. Waves and rips: We show them how waves bring water in, and rip currents carry it back out. If they can spot a rip, they can stay out of it. That could save their lives. Tap to pause or play."></video>`;
  const HOW = `<section><h2>How it works</h2>
    <p>Our team of professional watersports coaches go into schools and teach students the essentials of <b>tides</b>, <b>waves</b>, <b>winds</b> and <b>currents</b>.</p>
    <p>The sessions are fun and practical, and take place in the school hall. It's all visual and engaging, so the children learn through movement.</p>
    ${VIDEO}
    <p>This is knowledge that stays for life.</p></section>
    ${PROOF}`;
  const PRIVACY = `<details class="ss-priv"><summary>How your details are used</summary>
    <p>Tide School CIC runs Sea Sense and holds what you send, in Google Forms and Sheets. Students can sign up their school too: we don't ask for your name or your own email. We use the school contact email and any comments only to arrange the Sea Sense day. We also show funders how many people want it at each school. They see school names and totals, never email addresses or comments.</p>
    <p>To see or delete your details, email <a href="mailto:enquiries@tidalcompass.com">enquiries@tidalcompass.com</a>.</p></details>`;
  // One short paragraph, then the form (William, 24 Dec 2026: simpler than numbered steps).
  const book = (school, town) => `<section class="ss-form" id="ssBook"><h2>Get booked in</h2>
    <p>Anyone can sign up a school, and it's free. We look for the funding, then a local coach comes in for the morning: an all-school assembly, followed by workshops for three groups of 60 students.</p>
    <p>Every family also gets a free digital Book of Tides and a year of the full 3D Beach Forecast iPhone app.</p>
    ${form(school, town)}</section>`;
  const form = (school, town) => `<div id="ssForm">
    <p class="fb-label" id="ssWhoL">I'm a</p><div class="fb-topics" role="group" aria-labelledby="ssWhoL" id="ssWho">${WHO.map(w => `<button type="button" aria-pressed="false">${w}</button>`).join("")}</div>
    <label class="fb-label" for="ssSchool">School</label><input id="ssSchool" type="text" maxlength="120" autocomplete="off" autocapitalize="words" value="${esc(school)}">
    <label class="fb-label" for="ssTown">Town or village</label><input id="ssTown" type="text" maxlength="80" autocomplete="off" autocapitalize="words" value="${esc(town)}">
    <label class="fb-label" for="ssContact">School contact email</label><p class="ss-note" id="ssContactN"></p><input id="ssContact" type="email" maxlength="200" autocomplete="off" inputmode="email" aria-describedby="ssContactN">
    <label class="fb-label" for="ssComments">Additional comments (optional)</label><p class="ss-note" id="ssCommentsN">Please don't include names or personal details.</p><textarea id="ssComments" rows="3" maxlength="600" aria-describedby="ssCommentsN"></textarea>
    <p class="fb-msg" id="ssMsg" role="alert"></p>
    <button type="button" class="primary" id="ssSend">Sign up</button>
    <p class="ss-note">This registers interest. It doesn't commit the school to anything.</p>${PRIVACY}</div>`;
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
    const text = `I've signed up ${a.school} for a free Sea Sense Day, where a local coach teaches the children how the sea works. The more of us who sign up, the stronger the case for funding. It takes a minute:`;
    root.querySelector("#ssForm").innerHTML = `<h3 tabindex="-1" id="ssDone">Thank you</h3>
      <p>${sent ? "" : "<b>Sample: nothing was sent.</b> "}You've signed up <b>${esc(a.school)}</b>, ${esc(a.town)}.</p>
      <p><b>Every sign-up makes the case stronger.</b> Could you ask other parents and teachers to add their names?</p>
      <button type="button" class="primary" id="ssShare">Share with your school community</button>
      <p class="fb-msg" id="ssShareMsg" role="status"></p>
      <button type="button" class="learn-more" id="ssAgain">Sign up another school</button>`;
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
    // Everyone gives a school contact (William, 24 Dec 2026: essential, to book the day in). Nobody is asked for their own name or personal email, so students can fill it in too (William: no age tick).
    const label = () => { $("ssContactN").textContent = who() === STAFF ? "Your school email, so we can book in the Sea Sense day with you."
        : who() === STUDENT ? "The school office's email, not your own. It's usually on the school's website." : "A member of staff or the school office, so we can book in the Sea Sense day. The office email is usually on the school's website."; };
    label();
    $("ssWho").querySelectorAll("button").forEach(b => b.addEventListener("click", () => { $("ssWho").querySelectorAll("button").forEach(x => x.setAttribute("aria-pressed", x === b)); label(); }));
    $("ssSend").addEventListener("click", async () => {
      const a = { who: who(), school: $("ssSchool").value.trim(), town: $("ssTown").value.trim(), contact: $("ssContact").value.trim(), comments: $("ssComments").value.trim() };
      const bad = !a.who ? ["ssWho", "Please choose who you are."] : !a.school ? ["ssSchool", "Please add the school's name."] : !a.town ? ["ssTown", "Please add the town or village."]
        : !a.contact ? ["ssContact", "Please add a contact email for the school."] : !$("ssContact").checkValidity() ? ["ssContact", "Please check the school's email address."]
        : null;
      if (bad) { $("ssMsg").textContent = bad[1]; ($(bad[0]).matches("div") ? $(bad[0]).querySelector("button") : $(bad[0])).focus(); return; }
      $("ssSend").disabled = true; $("ssMsg").textContent = "Sending…";
      try { thanks(root, a, await send(a)); } catch { $("ssMsg").textContent = "Couldn't send. Check your signal and try again."; $("ssSend").disabled = false; }
    });
  }
  // The video plays only while on screen. With Reduce Motion, or if the phone won't start them by itself (Low Power Mode), it shows a play button instead.
  function clips(root) {
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches, play = v => v.play().catch(e => { if (e.name === "NotAllowedError") v.controls = true; });
    const seen = new IntersectionObserver(es => es.forEach(({ target: v, isIntersecting }) => { if (!isIntersecting) v.pause(); else if (!v.dataset.off) play(v); }), { threshold: .5 });
    root.querySelectorAll(".ss-video").forEach(v => {
      v.muted = true; if (still) { v.controls = true; return; }
      const flip = () => { if (v.controls) return; if (v.paused) { delete v.dataset.off; play(v); } else { v.dataset.off = 1; v.pause(); } };
      v.addEventListener("click", flip); v.addEventListener("keydown", e => { if (e.key === " " || e.key === "Enter") { e.preventDefault(); flip(); } });
      seen.observe(v);
    });
  }
  // back: HTML for the strip on top (the app passes its own); from: { school, town } from a shared link.
  function render(root, { back = "", school = "", town = "" } = {}) {
    root.innerHTML = back + `<article class="ss">${PROBLEM}${HOW}${book(school, town)}</article>`; wire(root); clips(root);
    root.querySelector("#ssGo").addEventListener("click", () => root.querySelector("#ssBook").scrollIntoView({ behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" }));
  }
  return { render };
})();
