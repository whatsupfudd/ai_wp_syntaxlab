/* RETIRED: EasyWordy easyWordy_v2.js owns the transport. Do not load this script. */
/*
(function () {
  const root = document.getElementById('wsConnector');
  const status = document.getElementById('sl-transport');
  if (!root || !status) return;
  // Existing host transport SID (host injection preferred; launcher query fallback).
  const sid = root.dataset.ewSid || new URLSearchParams(location.search).get('sid');
  if (!sid) { status.textContent = 'EasyWordy transport session required. Open SyntaxLab through the host launcher.'; return; }
  const path = new URL(root.dataset.ewApiBase || location.origin);
  path.pathname = root.dataset.slWsPath;
  path.search = '';
  path.protocol = path.protocol === 'https:' ? 'wss:' : 'ws:';
  path.searchParams.set('sid', sid);
  root.setAttribute('hx-ext', 'ws');
  root.setAttribute('ws-connect', path.toString());
  let connected = false;
  let pending = 0;
  root.addEventListener('htmx:wsOpen', () => { connected = true; pending = 0; status.textContent = 'Connected'; });
  root.addEventListener('htmx:wsClose', () => { connected = false; pending = 0; status.textContent = 'Connection interrupted; assessments continue on SyntaxLab.'; });
  root.addEventListener('htmx:wsAfterSend', () => { pending += 1; });
  root.addEventListener('htmx:wsAfterMessage', () => { pending = Math.max(0, pending - 1); });
  if (window.htmx) window.htmx.process(root);
  // Every tick uses exactly the same ws-send form as a manual refresh.
  // Removing the running view removes the form and therefore stops polling.
  window.setInterval(() => {
    const poll = root.querySelector('form.sl-poll');
    if (connected && pending === 0 && poll) poll.requestSubmit();
  }, 2500);
}());
*/
