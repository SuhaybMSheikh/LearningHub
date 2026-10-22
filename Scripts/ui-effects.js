/* LearningHub - purely visual effects for Theme3D.css.
   Does not touch forms, postbacks, validation or any page data.
   If this file fails to load, every page still works and looks fine. */
(function () {
    "use strict";

    var root = document.documentElement;
    var body = document.body;
    if (!body) { return; }

    var reduceMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    var finePointer = window.matchMedia && window.matchMedia("(hover: hover) and (pointer: fine)").matches;

    /* 1. Highlight the nav link for the current page. */
    var here = location.pathname.toLowerCase();
    document.querySelectorAll("header nav a[href]").forEach(function (link) {
        var path;
        try { path = new URL(link.href, location.href).pathname.toLowerCase(); } catch (e) { return; }
        if (path === here) { link.classList.add("is-active"); link.setAttribute("aria-current", "page"); }
    });

    /* 2. Header shadow on scroll + expose header height for sticky panels. */
    var header = document.querySelector("body.public-page header");
    if (header) {
        var setHeight = function () { body.style.setProperty("--lh-header-h", header.offsetHeight + "px"); };
        var onScroll = function () { header.classList.toggle("is-scrolled", window.scrollY > 8); };
        setHeight();
        onScroll();
        window.addEventListener("resize", setHeight);
        window.addEventListener("scroll", onScroll, { passive: true });
    }

    /* 3. Gentle scroll-reveal for cards and tiles. */
    var revealSelector = [
        ".public-lesson-card", ".public-about-panel", ".public-intro", ".public-meal-teaser",
        ".dashboard-card", ".dashboard-shell > ul li", ".dashboard-more",
        ".admin-management-card", ".admin-stats li", ".app-stats li"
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
            el.style.transitionDelay = Math.min(index * 70, 420) + "ms";
            el.classList.add("lh-reveal");
            observer.observe(el);
        });
    }

    /* 4. 3D tilt that follows the mouse (desktop only). */
    if (!reduceMotion && finePointer) {
        var tiltSelector = ".public-lesson-card, .dashboard-card, .public-about-panel, .admin-management-card";
        var maxTilt = 6;

        document.querySelectorAll(tiltSelector).forEach(function (card) {
            var frame = 0;
            card.addEventListener("pointermove", function (e) {
                var rect = card.getBoundingClientRect();
                var x = (e.clientX - rect.left) / rect.width;
                var y = (e.clientY - rect.top) / rect.height;
                cancelAnimationFrame(frame);
                frame = requestAnimationFrame(function () {
                    card.style.setProperty("--ry", ((x - 0.5) * maxTilt * 2).toFixed(2) + "deg");
                    card.style.setProperty("--rx", ((0.5 - y) * maxTilt * 2).toFixed(2) + "deg");
                    card.style.setProperty("--mx", (x * 100).toFixed(1) + "%");
                    card.style.setProperty("--my", (y * 100).toFixed(1) + "%");
                });
            });
            card.addEventListener("pointerleave", function () {
                cancelAnimationFrame(frame);
                card.style.setProperty("--rx", "0deg");
                card.style.setProperty("--ry", "0deg");
            });
        });

        /* Hero illustration leans toward the cursor. */
        var hero = document.querySelector(".public-hero");
        var art = document.querySelector(".public-hero-art");
        if (hero && art && window.innerWidth > 900) {
            hero.addEventListener("pointermove", function (e) {
                var rect = hero.getBoundingClientRect();
                var x = (e.clientX - rect.left) / rect.width - 0.5;
                var y = (e.clientY - rect.top) / rect.height - 0.5;
                art.style.transform = "perspective(1400px) rotateY(" + (-10 + x * 14).toFixed(2) + "deg) rotateX(" + (5 - y * 10).toFixed(2) + "deg)";
            });
            hero.addEventListener("pointerleave", function () { art.style.transform = ""; });
        }
    }
}());
