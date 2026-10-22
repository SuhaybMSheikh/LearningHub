/* LearningHub - purely visual effects for Theme3D.css.
   Smooth scrolling (Lenis), parallax, scroll-linked text, marquee, reveals and 3D tilt.
   Does not touch forms, postbacks, validation or any page data.
   If this file (or Lenis) fails to load, every page still works with normal scrolling. */
(function () {
    "use strict";

    var root = document.documentElement;
    var body = document.body;
    if (!body) { return; }

    var mq = function (q) { return !!(window.matchMedia && window.matchMedia(q).matches); };
    var reduceMotion = mq("(prefers-reduced-motion: reduce)");
    var finePointer = mq("(hover: hover) and (pointer: fine)");
    var clamp = function (v, a, b) { return Math.max(a, Math.min(b, v)); };

    /* ------------------------------------------------------------------
       1. Highlight the nav link for the current page.
       ------------------------------------------------------------------ */
    var here = location.pathname.toLowerCase();
    document.querySelectorAll("header nav a[href]").forEach(function (link) {
        var path;
        try { path = new URL(link.href, location.href).pathname.toLowerCase(); } catch (e) { return; }
        if (path === here) { link.classList.add("is-active"); link.setAttribute("aria-current", "page"); }
    });

    /* ------------------------------------------------------------------
       2. Smooth scrolling with Lenis (desktop wheel/trackpad; touch stays native).
       Inner scroll areas (Meal Builder ingredient list, textareas, selects) keep
       their own native scrolling.
       ------------------------------------------------------------------ */
    var lenis = null;
    if (!reduceMotion && typeof window.Lenis === "function") {
        try {
            lenis = new window.Lenis({
                autoRaf: true,
                lerp: 0.09,
                wheelMultiplier: 1,
                smoothWheel: true,
                anchors: { offset: -90 },
                allowNestedScroll: true,
                prevent: function (node) {
                    return !!(node && node.closest && node.closest(".ingredient-list, textarea, select, [data-lenis-prevent]"));
                }
            });
            window.lhLenis = lenis;
        } catch (e) { lenis = null; }
    }
    var scrollY = function () { return lenis ? lenis.scroll : window.scrollY; };

    /* ------------------------------------------------------------------
       3. Scroll progress bar + back-to-top button (injected, decorative).
       ------------------------------------------------------------------ */
    var progress = document.createElement("div");
    progress.className = "lh-progress";
    progress.setAttribute("aria-hidden", "true");
    body.appendChild(progress);

    var toTop = document.createElement("button");
    toTop.type = "button";
    toTop.className = "lh-to-top";
    toTop.setAttribute("aria-label", "Back to top");
    toTop.innerHTML = '<svg viewBox="0 0 48 48" aria-hidden="true"><circle class="lh-to-top-track" cx="24" cy="24" r="21"/><circle class="lh-to-top-ring" cx="24" cy="24" r="21"/><path d="M24 31V17m-6 6 6-6 6 6"/></svg>';
    toTop.addEventListener("click", function () {
        if (lenis) { lenis.scrollTo(0, { duration: 1.4 }); } else { window.scrollTo({ top: 0, behavior: reduceMotion ? "auto" : "smooth" }); }
    });
    body.appendChild(toTop);
    var ring = toTop.querySelector(".lh-to-top-ring");
    var ringLength = 2 * Math.PI * 21;
    if (ring) { ring.style.strokeDasharray = ringLength; }

    /* ------------------------------------------------------------------
       4. Header: shadow when scrolled, hides on the way down, returns on the way up.
       ------------------------------------------------------------------ */
    var header = document.querySelector("body.public-page header");
    var setHeaderHeight = function () {
        if (header) { body.style.setProperty("--lh-header-h", header.offsetHeight + "px"); }
    };
    setHeaderHeight();
    window.addEventListener("resize", setHeaderHeight);

    /* ------------------------------------------------------------------
       5. Scroll-linked text: words light up as the paragraph scrolls past.
       ------------------------------------------------------------------ */
    var fillTexts = [];
    if (!reduceMotion) {
        document.querySelectorAll(".lh-fill-text").forEach(function (el) {
            if (el.children.length) { return; } /* plain text headings only */
            var text = el.textContent.trim();
            el.setAttribute("aria-label", text);
            el.textContent = "";
            var words = text.split(/\s+/).map(function (word, i) {
                var span = document.createElement("span");
                span.className = "lh-word";
                span.setAttribute("aria-hidden", "true");
                span.textContent = word;
                el.appendChild(span);
                if (i < text.split(/\s+/).length - 1) { el.appendChild(document.createTextNode(" ")); }
                return span;
            });
            el.classList.add("is-split");
            fillTexts.push({ el: el, words: words, lit: -1 });
        });
    }

    /* ------------------------------------------------------------------
       6. Parallax: any element with data-speed moves at a different rate;
          data-rotate adds a slow scroll-linked spin. Lesson images drift too.
       ------------------------------------------------------------------ */
    var parallax = [];
    if (!reduceMotion) {
        document.querySelectorAll("[data-speed]").forEach(function (el) {
            parallax.push({
                el: el,
                measure: el.parentElement || el,
                hero: !!el.closest(".lh-hero"),
                speed: parseFloat(el.getAttribute("data-speed")) || 0,
                rotate: parseFloat(el.getAttribute("data-rotate")) || 0
            });
        });
        document.querySelectorAll(".public-lesson-image").forEach(function (img) {
            img.classList.add("lh-parallax-img");
            parallax.push({ el: img, measure: img.parentElement || img, hero: false, speed: 0.045, rotate: 0, limit: 26 });
        });
    }

    /* ------------------------------------------------------------------
       7. Marquee ribbons: run continuously, speed up with scroll velocity
          and flip direction with the scroll direction.
       ------------------------------------------------------------------ */
    var marquees = [];
    document.querySelectorAll("[data-marquee]").forEach(function (track) {
        /* Duplicate the content so the loop is seamless. */
        var original = track.innerHTML;
        track.innerHTML = original + original + original;
        marquees.push({ el: track, dir: parseFloat(track.getAttribute("data-marquee")) || 1, x: 0, width: 0 });
    });
    var measureMarquees = function () {
        marquees.forEach(function (m) { m.width = m.el.scrollWidth / 3; });
    };
    measureMarquees();
    window.addEventListener("resize", measureMarquees);
    window.addEventListener("load", measureMarquees);

    /* ------------------------------------------------------------------
       8. Frame loop - one requestAnimationFrame drives everything above.
       ------------------------------------------------------------------ */
    var heroEl = document.querySelector(".lh-hero");
    var statementEl = document.querySelector(".lh-statement");
    var lastY = scrollY();
    var direction = 1;
    var viewportH = window.innerHeight;
    window.addEventListener("resize", function () { viewportH = window.innerHeight; });

    var frame = function () {
        var y = scrollY();
        var delta = y - lastY;
        lastY = y;
        if (delta > 0.5) { direction = 1; } else if (delta < -0.5) { direction = -1; }

        var max = Math.max(1, root.scrollHeight - viewportH);
        var p = clamp(y / max, 0, 1);
        progress.style.transform = "scaleX(" + p.toFixed(4) + ")";
        toTop.classList.toggle("is-visible", y > viewportH * 0.8);
        if (ring) { ring.style.strokeDashoffset = (ringLength * (1 - p)).toFixed(2); }

        if (header) {
            header.classList.toggle("is-scrolled", y > 8);
            var hide = y > 320 && direction === 1 && !header.contains(document.activeElement);
            header.classList.toggle("is-hidden", hide);
            body.classList.toggle("lh-header-hidden", hide);
        }

        for (var i = 0; i < parallax.length; i++) {
            var item = parallax[i];
            var move, turn;
            if (item.hero) {
                /* Hero layers start at rest and drift apart as the page scrolls away. */
                if (y > viewportH * 1.6) { continue; }
                move = -y * item.speed;
                turn = y * item.rotate;
            } else {
                /* Others are measured on their (untransformed) parent and rest when centred. */
                var rect = item.measure.getBoundingClientRect();
                if (rect.bottom < -200 || rect.top > viewportH + 200) { continue; }
                var offset = (rect.top + rect.height / 2) - viewportH / 2;
                move = offset * item.speed;
                if (item.limit) { move = clamp(move, -item.limit, item.limit); }
                turn = offset * item.rotate;
            }
            item.el.style.setProperty("--py", move.toFixed(1) + "px");
            if (item.rotate) { item.el.style.setProperty("--pr", turn.toFixed(2) + "deg"); }
        }

        /* Hero hands off to the statement card: hero fades/lifts, card rises and settles. */
        if (heroEl && !reduceMotion && window.innerWidth > 900) {
            var hp = clamp(y / (heroEl.offsetHeight * 0.85), 0, 1);
            heroEl.style.setProperty("--hp", hp.toFixed(3));
        }
        if (statementEl && !reduceMotion && window.innerWidth > 900) {
            var sr = statementEl.parentElement ? statementEl.getBoundingClientRect() : null;
            /* Measure without our own transform: use the hero bottom as the anchor. */
            var heroBottom = heroEl ? heroEl.getBoundingClientRect().bottom : sr.top;
            var sp = clamp(1 - (heroBottom - viewportH * 0.35) / (viewportH * 0.6), 0, 1);
            statementEl.style.setProperty("--sp", sp.toFixed(3));
        }

        for (var f = 0; f < fillTexts.length; f++) {
            var t = fillTexts[f];
            var r = t.el.getBoundingClientRect();
            var amount = clamp((viewportH * 0.85 - r.top) / (viewportH * 0.55 + r.height * 0.4), 0, 1);
            var lit = Math.round(amount * t.words.length);
            if (lit !== t.lit) {
                for (var w = 0; w < t.words.length; w++) { t.words[w].classList.toggle("is-lit", w < lit); }
                t.lit = lit;
            }
        }

        if (!reduceMotion) {
            var boost = clamp(Math.abs(delta) * 0.35, 0, 18);
            for (var m = 0; m < marquees.length; m++) {
                var mk = marquees[m];
                if (!mk.width) { continue; }
                mk.x -= (0.55 + boost) * mk.dir * direction;
                if (mk.x <= -mk.width) { mk.x += mk.width; }
                if (mk.x > 0) { mk.x -= mk.width; }
                mk.el.style.transform = "translate3d(" + mk.x.toFixed(2) + "px,0,0)";
            }
        }

        requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);

    /* ------------------------------------------------------------------
       9. Gentle scroll-reveal for cards and tiles.
       ------------------------------------------------------------------ */
    var revealSelector = [
        ".public-lesson-card", ".public-about-panel", ".public-intro:not(.lh-statement)", ".public-meal-teaser",
        ".public-filters", ".public-notice", ".public-detail-card", ".lh-section-head",
        ".dashboard-card", ".dashboard-shell > ul li", ".dashboard-more",
        ".admin-management-card", ".admin-stats li", ".app-stats li",
        ".app-page table", ".app-page fieldset"
    ].join(",");
    if (!reduceMotion && "IntersectionObserver" in window) {
        root.classList.add("lh-js");
        var observer = new IntersectionObserver(function (entries) {
            entries.forEach(function (entry) {
                if (entry.isIntersecting) {
                    entry.target.classList.add("is-visible");
                    observer.unobserve(entry.target);
                }
            });
        }, { threshold: 0.12, rootMargin: "0px 0px -40px 0px" });

        var groups = new Map();
        document.querySelectorAll(revealSelector).forEach(function (el) {
            var parent = el.parentElement;
            var index = groups.get(parent) || 0;
            groups.set(parent, index + 1);
            el.style.transitionDelay = Math.min(index * 90, 450) + "ms";
            el.classList.add("lh-reveal");
            observer.observe(el);
        });
    }

    /* ------------------------------------------------------------------
       10. 3D tilt that follows the mouse (desktop only).
       ------------------------------------------------------------------ */
    if (!reduceMotion && finePointer) {
        var tiltSelector = ".public-lesson-card, .dashboard-card, .public-about-panel, .admin-management-card";
        var maxTilt = 6;

        document.querySelectorAll(tiltSelector).forEach(function (card) {
            var raf = 0;
            card.addEventListener("pointermove", function (e) {
                var rect = card.getBoundingClientRect();
                var x = (e.clientX - rect.left) / rect.width;
                var y = (e.clientY - rect.top) / rect.height;
                cancelAnimationFrame(raf);
                raf = requestAnimationFrame(function () {
                    card.style.setProperty("--ry", ((x - 0.5) * maxTilt * 2).toFixed(2) + "deg");
                    card.style.setProperty("--rx", ((0.5 - y) * maxTilt * 2).toFixed(2) + "deg");
                    card.style.setProperty("--mx", (x * 100).toFixed(1) + "%");
                    card.style.setProperty("--my", (y * 100).toFixed(1) + "%");
                });
            });
            card.addEventListener("pointerleave", function () {
                cancelAnimationFrame(raf);
                card.style.setProperty("--rx", "0deg");
                card.style.setProperty("--ry", "0deg");
            });
        });

        /* Hero visual leans toward the cursor (on top of the scroll parallax). */
        var hero = document.querySelector(".lh-hero");
        var visual = document.querySelector(".lh-hero-visual");
        if (hero && visual) {
            hero.addEventListener("pointermove", function (e) {
                var rect = hero.getBoundingClientRect();
                var x = (e.clientX - rect.left) / rect.width - 0.5;
                var y = (e.clientY - rect.top) / rect.height - 0.5;
                visual.style.setProperty("--hx", (x * 16).toFixed(2) + "deg");
                visual.style.setProperty("--hy", (-y * 12).toFixed(2) + "deg");
                visual.style.setProperty("--mx", (x * 26).toFixed(1) + "px");
                visual.style.setProperty("--my", (y * 26).toFixed(1) + "px");
            });
            hero.addEventListener("pointerleave", function () {
                visual.style.setProperty("--hx", "0deg");
                visual.style.setProperty("--hy", "0deg");
                visual.style.setProperty("--mx", "0px");
                visual.style.setProperty("--my", "0px");
            });
        }
    }
}());
