// Run in a signed-in TikTok Studio tab at https://www.tiktok.com/tiktokstudio/content.
// Starts in the background and stores its result in window.tiktokStats: read that until done is true.
// The result holds CSV rows (no header) for data/stats.csv and data/retention.csv, and checks: see SCRAPING.md.
window.tiktokStats = { done: false };
(async () => {
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const today = new Date().toLocaleDateString('en-CA'); // YYYY-MM-DD, local time
  const pct = (x) => (x == null ? '' : Math.round(x * 1000) / 10);
  const csv = (s) => `"${String(s ?? '').replace(/"/g, '""').replace(/\s+/g, ' ').trim()}"`;

  // The post list is virtualised, so collect IDs while scrolling through it.
  // Posts with no description have no link, so read each row's ID from its React props.
  const ids = new Set();
  const rowId = (row) => {
    const key = Object.keys(row).find((k) => k.startsWith('__reactFiber$'));
    for (let f = row[key], i = 0; f && i < 15; f = f.return, i++) {
      for (const v of Object.values(f.memoizedProps || {})) {
        const id = v && typeof v === 'object' && (v.item_id || v.aweme_id || v.itemId || v.id);
        if (id && /^\d{15,}$/.test(String(id))) return String(id);
      }
    }
    return null;
  };
  const grab = () =>
    document.querySelectorAll('[data-tt="components_RowLayout_FlexRow"]').forEach((row) => {
      const id = rowId(row);
      if (id) ids.add(id);
    });
  const scrollers = () =>
    [...document.querySelectorAll('*')].filter(
      (e) => e.scrollHeight > e.clientHeight + 50 && /auto|scroll/.test(getComputedStyle(e).overflowY),
    );
  // The header's "Posts N" is the target. It reads 0 while the page loads, so wait up to 15 seconds.
  let expected = 0;
  for (let i = 0; i < 30 && !(expected > 0); i++) {
    expected = Number((document.body.innerText.match(/Posts\s+(\d+)/) || [])[1]);
    if (!(expected > 0)) await sleep(500);
  }
  if (!(expected > 0)) throw new Error('No "Posts N" header above 0: is the page signed in?');
  // More posts load as the list scrolls, sometimes slowly, so keep scrolling until every post
  // is found or nothing new appears for 20 seconds.
  window.scrollTo(0, 0);
  let still = 0;
  while (ids.size < expected && still < 30) {
    const before = ids.size;
    grab();
    const list = scrollers();
    const atEnd = list.length > 0 && list.every((e) => e.scrollTop + e.clientHeight >= e.scrollHeight - 5);
    list.forEach((e) => (e.scrollTop = atEnd ? e.scrollTop - 600 : e.scrollTop + 300));
    window.scrollBy(0, 300);
    await sleep(700);
    grab();
    still = ids.size === before ? still + 1 : 0;
  }

  const types = [
    'video_info',
    'video_per_duration_realtime',
    'video_finish_rate_realtime',
    'video_retention_rate_realtime',
    'video_traffic_source_percent_realtime',
  ];
  const stats = [];
  const retention = [];
  const skipped = [];
  for (const id of ids) {
    const q = encodeURIComponent(JSON.stringify(types.map((t) => ({ insigh_type: t, aweme_id: id }))));
    const j = await (await fetch(`/aweme/v2/data/insight/?aid=1988&locale=en-GB&tz_offset=0&type_requests=${q}`)).json();
    const v = j.video_info;
    if (j.status_code !== 0 || !v) {
      skipped.push(`${id}: status ${j.status_code} ${j.status_msg || ''}`);
      continue;
    }
    const s = v.statistics || {};
    const curve = j.video_retention_rate_realtime?.value?.list || [];
    const src = Object.fromEntries((j.video_traffic_source_percent_realtime?.value?.value || []).map((x) => [x.key, x.value]));
    const known = ['For You', 'Follow', 'Personal Profile', 'Search'];
    const other = Object.entries(src).filter(([k]) => !known.includes(k)).reduce((a, [, x]) => a + x, 0);
    stats.push(
      [
        today,
        id,
        csv(v.desc),
        new Date(v.create_time * 1000).toISOString(),
        s.play_count,
        s.digg_count,
        s.comment_count,
        s.share_count,
        j.video_per_duration_realtime?.value?.value ?? '',
        pct(j.video_finish_rate_realtime?.value?.value),
        pct(curve.find((p) => p.timestamp === '3000')?.value),
        pct(src['For You']),
        pct(src['Follow']),
        pct(src['Personal Profile']),
        pct(src['Search']),
        Object.keys(src).length ? pct(other) : '',
      ].join(','),
    );
    curve.forEach((p) => retention.push([today, id, Number(p.timestamp) / 1000, pct(p.value)].join(',')));
    await sleep(500);
  }
  // Hashes of each output as a file with a final newline, to check the copy written to disk.
  const sha256 = async (text) =>
    [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text + '\n')))]
      .map((b) => b.toString(16).padStart(2, '0'))
      .join('');
  const out = { stats: stats.join('\n'), retention: retention.join('\n') };
  return {
    expected,
    count: ids.size,
    skipped,
    ...out,
    sha256: { stats: await sha256(out.stats), retention: await sha256(out.retention) },
  };
})().then(
  (result) => (window.tiktokStats = { done: true, ...result }),
  (error) => (window.tiktokStats = { done: true, error: String(error) }),
);
'started';
