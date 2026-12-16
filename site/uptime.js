// Set from `terraform output status_page_url_key` once the status page exists.
const STATUS_PAGE_KEY = "";
const MONITOR_ID = 803335422;

const el = document.getElementById("live-stats");
if (el && STATUS_PAGE_KEY) {
  fetch(`https://stats.uptimerobot.com/api/getMonitor/${STATUS_PAGE_KEY}?m=${MONITOR_ID}`)
    .then((r) => (r.ok ? r.json() : Promise.reject(r.status)))
    .then(({ monitor }) => {
      const uptime = Number(monitor["30dRatio"].ratio);
      const ms = Math.round(monitor.responseTimeStats.avg_response_time);
      if (!Number.isFinite(uptime) || !Number.isFinite(ms)) return;
      el.textContent = ` · ${uptime.toFixed(2)}% uptime (30d) · ${ms} ms avg response`;
      el.hidden = false;
    })
    .catch(() => {});
}
