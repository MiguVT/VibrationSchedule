(function () {
  "use strict";

  const KEY = "vibschedule-preview";
  const defaults = { enabled: 1, start: "22:00", end: "08:00", restore: 1 };
  const timePattern = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;

  function load() {
    try {
      return Object.assign({}, defaults, JSON.parse(localStorage.getItem(KEY) || "{}"));
    } catch (e) {
      return Object.assign({}, defaults);
    }
  }

  function persist(cfg) {
    try {
      localStorage.setItem(KEY, JSON.stringify(cfg));
    } catch (e) {
      // The preview still works when storage is unavailable.
    }
  }

  function toMinutes(value) {
    const parts = value.split(":");
    return parseInt(parts[0], 10) * 60 + parseInt(parts[1], 10);
  }

  function evaluate(cfg) {
    const now = new Date();
    const nowMin = now.getHours() * 60 + now.getMinutes();
    const start = toMinutes(cfg.start);
    const end = toMinutes(cfg.end);
    let windowOn = false;
    if (cfg.enabled === 1 && start !== end) {
      windowOn = start < end
        ? nowMin >= start && nowMin < end
        : nowMin >= start || nowMin < end;
    }
    const active = windowOn ? 1 : 0;
    return {
      enabled: cfg.enabled,
      start: cfg.start,
      end: cfg.end,
      active: active,
      vibrate_on: active ? 0 : cfg.restore,
      next_change: cfg.enabled === 1 && start !== end
        ? (windowOn ? cfg.end : cfg.start)
        : ""
    };
  }

  function renderState(cfg) {
    const st = evaluate(cfg);
    return [
      "enabled=" + st.enabled,
      "start=" + st.start,
      "end=" + st.end,
      "active=" + st.active,
      "vibrate_on=" + st.vibrate_on,
      "next_change=" + st.next_change
    ].join("\n");
  }

  window.ksu = {
    exec: function (cmd) {
      const cfg = load();
      if (/\/vibctl get(?:\s|$)/.test(cmd)) {
        return renderState(cfg);
      }
      if (/\/vibctl set\s/.test(cmd)) {
        const args = cmd.trim().split(/\s+/).slice(-3);
        const enabled = parseInt(args[0], 10);
        const start = args[1];
        const end = args[2];
        if ((enabled !== 0 && enabled !== 1) ||
            !timePattern.test(start) || !timePattern.test(end)) {
          return "error: invalid input";
        }
        persist(Object.assign({}, cfg, { enabled: enabled, start: start, end: end }));
        return "ok";
      }
      if (/\/vibctl apply(?:\s|$)/.test(cmd)) {
        return "ok";
      }
      return "";
    }
  };
})();
