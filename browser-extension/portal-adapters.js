(() => {
  const providers = [
    { key: "greenhouse", test: h => /(^|\.)greenhouse\.io$|(^|\.)greenhouse\.com$/.test(h) },
    { key: "lever", test: h => /(^|\.)lever\.co$|(^|\.)lever\.jobs$/.test(h) },
    { key: "workday", test: h => /(^|\.)myworkdayjobs\.com$/.test(h) },
    { key: "successfactors", test: h => /successfactors|sapsf\./.test(h) },
    { key: "ashby", test: h => /(^|\.)ashbyhq\.com$/.test(h) }
  ];
  const selectors = {
    greenhouse: {
      fullName: ["#name"],
      firstName: ["#first_name"],
      lastName: ["#last_name"],
      email: ["#email"],
      phone: ["#phone"],
      location: ["#location"],
      linkedinUrl: ['input[name="job_application[answers_attributes][][text_value]"][id*="linkedin" i]'],
      portfolioUrl: ['input[id*="website" i]', 'input[id*="portfolio" i]']
    },
    lever: {
      fullName: ['input[name="name"]'],
      email: ['input[name="email"]'],
      phone: ['input[name="phone"]'],
      linkedinUrl: ['input[name*="linkedin" i]', 'input[id*="linkedin" i]'],
      portfolioUrl: ['input[name*="portfolio" i]', 'input[name*="website" i]'],
      applicationText: ['textarea[name="comments"]']
    },
    workday: {
      firstName: ['input[data-automation-id="legalNameSection_firstName"]'],
      lastName: ['input[data-automation-id="legalNameSection_lastName"]'],
      email: ['input[data-automation-id="email"]'],
      phone: ['input[data-automation-id*="phone-number"]'],
      location: ['input[data-automation-id*="addressSection_city"]']
    },
    successfactors: {
      firstName: ['input[id*="firstName" i]'],
      lastName: ['input[id*="lastName" i]'],
      email: ['input[type="email"]'],
      phone: ['input[type="tel"]']
    },
    ashby: {
      fullName: ['input[name="name"]'],
      email: ['input[name="email"]'],
      phone: ['input[name="phone"]'],
      linkedinUrl: ['input[name*="linkedin" i]'],
      portfolioUrl: ['input[name*="website" i]', 'input[name*="portfolio" i]']
    }
  };
  const safeValue = (key, p) => {
    if (key === "firstName") return String(p.fullName || "").trim().split(/\s+/)[0] || "";
    if (key === "lastName") return String(p.fullName || "").trim().split(/\s+/).slice(1).join(" ");
    return String(p[key] || "");
  };
  const visibleSafe = (el) => {
    if (!el || el.disabled || el.readOnly || el.type === "password" || el.type === "hidden" || el.type === "file" || el.type === "checkbox" || el.type === "radio") return false;
    const label = [el.getAttribute("aria-label"), el.getAttribute("name"), el.id].join(" ").toLowerCase();
    if (/(password|captcha|signature|consent|declar|authorization|authorisation|visa|sponsor|salary|birth|gender|race|ethnicity|disability|veteran|passport|national.?id)/.test(label)) return false;
    const style = getComputedStyle(el);
    return style.display !== "none" && style.visibility !== "hidden" && el.getClientRects().length > 0;
  };
  const write = (el, value) => {
    if (!value || !visibleSafe(el) || el.dataset.veloraFilled === "1") return false;
    const proto = el instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    const setter = Object.getOwnPropertyDescriptor(proto, "value")?.set;
    if (setter) setter.call(el, value); else el.value = value;
    el.dispatchEvent(new Event("input", { bubbles: true }));
    el.dispatchEvent(new Event("change", { bubbles: true }));
    el.dataset.veloraFilled = "1";
    return true;
  };
  window.VeloraPortalAdapters = {
    detect(host = location.hostname) {
      const h = String(host || "").toLowerCase();
      return providers.find(p => p.test(h))?.key || "generic";
    },
    applyKnownFields(form, pkg) {
      const provider = this.detect();
      const map = selectors[provider] || {};
      const result = { provider, filled: 0, fields: [] };
      for (const [key, list] of Object.entries(map)) {
        const value = safeValue(key, pkg);
        if (!value) continue;
        for (const selector of list) {
          let el = null;
          try { el = form.querySelector(selector); } catch { /* ignore invalid portal selector */ }
          if (el && write(el, value)) {
            result.filled++;
            result.fields.push(key);
            break;
          }
        }
      }
      return result;
    }
  };
})();