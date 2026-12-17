(function () {
  'use strict';

  /* Small enhancements with no dependencies. Every section reads without this file. */

  /* ---------- Theme preview: click or arrow keys ---------- */

  var themeDemo = document.querySelector('.theme-demo');

  if (themeDemo) {
    var themeButtons = Array.prototype.slice.call(themeDemo.querySelectorAll('.theme-btn[data-theme]'));
    var lightImg = themeDemo.querySelector('.theme-img--light');
    var darkImg = themeDemo.querySelector('.theme-img--dark');

    var showTheme = function (name) {
      var isDark = name === 'dark';
      themeDemo.setAttribute('data-theme', isDark ? 'dark' : 'light');

      themeButtons.forEach(function (button) {
        button.setAttribute('aria-pressed', button.getAttribute('data-theme') === name ? 'true' : 'false');
      });

      if (lightImg) {
        if (isDark) lightImg.setAttribute('aria-hidden', 'true');
        else lightImg.removeAttribute('aria-hidden');
      }
      if (darkImg) {
        if (isDark) darkImg.removeAttribute('aria-hidden');
        else darkImg.setAttribute('aria-hidden', 'true');
      }
    };

    themeButtons.forEach(function (button, index) {
      button.addEventListener('click', function () {
        showTheme(button.getAttribute('data-theme'));
      });

      button.addEventListener('keydown', function (event) {
        var next = null;
        var key = event.key;
        if (key === 'ArrowRight' || key === 'ArrowDown') next = (index + 1) % themeButtons.length;
        else if (key === 'ArrowLeft' || key === 'ArrowUp') next = (index - 1 + themeButtons.length) % themeButtons.length;
        else if (key === 'Home') next = 0;
        else if (key === 'End') next = themeButtons.length - 1;
        if (next === null) return;

        event.preventDefault();
        var target = themeButtons[next];
        showTheme(target.getAttribute('data-theme'));
        target.focus();
      });
    });

    showTheme('light');
  }

  /* ---------- Questions: one open panel at a time ---------- */

  var faqItems = Array.prototype.slice.call(document.querySelectorAll('.faq-item'));

  var setFaqItem = function (item, open) {
    var button = item.querySelector('.faq-toggle');
    if (!button) return;
    var panel = document.getElementById(button.getAttribute('aria-controls'));
    button.setAttribute('aria-expanded', open ? 'true' : 'false');
    item.classList.toggle('is-open', open);
    if (panel) panel.hidden = !open;
  };

  faqItems.forEach(function (item, index) {
    var button = item.querySelector('.faq-toggle');
    if (!button) return;
    setFaqItem(item, index === 0);
    button.addEventListener('click', function () {
      var willOpen = button.getAttribute('aria-expanded') !== 'true';
      faqItems.forEach(function (other) {
        if (other !== item) setFaqItem(other, false);
      });
      setFaqItem(item, willOpen);
    });
  });

  /* ---------- Wide screenshots: overflow panes with a working edge fade ---------- */

  var shotFrames = Array.prototype.slice.call(document.querySelectorAll('.shot-frame'));

  var syncFrame = function (frame) {
    var pane = frame.querySelector('.shot-pane');
    if (!pane) return;
    var figure = frame.closest('figure');
    var label = pane.getAttribute('data-shot-label') || 'App screenshot crop.';
    /* Sub-pixel rounding on rotated desktop tickets can add a pixel or two. */
    var scrollable = pane.scrollWidth > pane.clientWidth + 4;

    frame.classList.toggle('is-scrollable', scrollable);
    if (figure) figure.classList.toggle('is-scrollable', scrollable);

    if (scrollable) {
      pane.setAttribute('tabindex', '0');
      pane.setAttribute('role', 'group');
      pane.setAttribute('aria-label', label + ' Scroll sideways to see the full crop.');
    } else {
      pane.removeAttribute('tabindex');
      pane.removeAttribute('role');
      pane.removeAttribute('aria-label');
    }

    var atEnd = pane.scrollLeft + pane.clientWidth >= pane.scrollWidth - 2;
    frame.classList.toggle('is-at-end', atEnd);
  };

  var syncFrames = function () {
    shotFrames.forEach(syncFrame);
  };

  shotFrames.forEach(function (frame) {
    var pane = frame.querySelector('.shot-pane');
    if (!pane) return;
    pane.addEventListener('scroll', function () {
      var atEnd = pane.scrollLeft + pane.clientWidth >= pane.scrollWidth - 2;
      frame.classList.toggle('is-at-end', atEnd);
    }, { passive: true });
    if ('ResizeObserver' in window) {
      new ResizeObserver(function () { syncFrame(frame); }).observe(pane);
    }
  });

  syncFrames();
  window.addEventListener('load', syncFrames);
  window.addEventListener('resize', syncFrames);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(syncFrames);

  /* ---------- Header: mark the section in view ---------- */

  var navLinks = Array.prototype.slice.call(document.querySelectorAll('.site-nav a[href^="#"]'));
  var mainSections = Array.prototype.slice.call(document.querySelectorAll('main > section[id]'));

  var updateCurrentLink = function () {
    if (!navLinks.length) return;
    var line = 130;
    var current = '';
    mainSections.forEach(function (section) {
      if (section.getBoundingClientRect().top <= line) current = section.id;
    });
    navLinks.forEach(function (link) {
      if (link.getAttribute('href') === '#' + current) link.setAttribute('aria-current', 'location');
      else link.removeAttribute('aria-current');
    });
  };

  var spyQueued = false;
  var onScroll = function () {
    if (spyQueued) return;
    spyQueued = true;
    window.requestAnimationFrame(function () {
      spyQueued = false;
      updateCurrentLink();
    });
  };

  window.addEventListener('scroll', onScroll, { passive: true });
  window.addEventListener('resize', onScroll);
  updateCurrentLink();
})();
