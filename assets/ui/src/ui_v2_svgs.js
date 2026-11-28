// SVG sources of the owner-approved UI v2 (Figma file tdqR6YjMoXikKkTFAGLCb7). Our own drawings.
// Icons: 24x24 viewBox, stroke-only; render white (#FFFFFF) on transparent for tinting.
const ICON_STYLE = 'stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" fill="none"';
const ICONS = {
 cash:`<circle cx="12" cy="12" r="8.5"/><path d="M14.6 9.4h-3.3a1.65 1.65 0 0 0 0 3.3h1.4a1.65 1.65 0 0 1 0 3.3H9.4M12 7.6v1.8M12 16v1.8"/>`,
 reputation:`<path d="M12 3.6l2.6 5.4 5.9.7-4.4 4 1.2 5.9L12 16.7l-5.3 2.9 1.2-5.9-4.4-4 5.9-.7z"/>`,
 day:`<circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M5.6 18.4L7 17M17 7l1.4-1.4"/>`,
 night:`<path d="M19.5 14.6A7.6 7.6 0 1 1 9.4 4.5a6.1 6.1 0 0 0 10.1 10.1z"/>`,
 clock:`<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>`,
 store:`<path d="M4 9.5L5.5 4.5h13L20 9.5M4 9.5a2.7 2.7 0 0 0 5.3 0 2.7 2.7 0 0 0 5.4 0 2.7 2.7 0 0 0 5.3 0M5.5 11.6V20h13v-8.4M10 20v-4.5h4V20"/>`,
 lotmanager:`<rect x="5.5" y="5" width="13" height="15.5" rx="2"/><rect x="9" y="3.5" width="6" height="3" rx="1"/><path d="M9 11h6M9 14.5h6M9 18h3"/>`,
 shop:`<path d="M5.5 8.5h13l-1 11.5h-11z"/><path d="M9 8.5V7a3 3 0 0 1 6 0v1.5"/>`,
 quests:`<path d="M4.5 6.5L6 8l2.5-2.5M4.5 12.5L6 14l2.5-2.5M4.5 18.5L6 20l2.5-2.5M12 7h7.5M12 13h7.5M12 19h7.5"/>`,
 saves:`<path d="M3.5 7A1.5 1.5 0 0 1 5 5.5h4l2 2h8A1.5 1.5 0 0 1 20.5 9v8.5A1.5 1.5 0 0 1 19 19H5a1.5 1.5 0 0 1-1.5-1.5z"/>`,
 team:`<circle cx="9" cy="8.5" r="3"/><path d="M3.5 19c.5-3 2.8-4.8 5.5-4.8s5 1.8 5.5 4.8"/><circle cx="16.5" cy="9.5" r="2.5"/><path d="M16 14.3c2.4 0 4.2 1.5 4.6 4.2"/>`,
 findplayers:`<circle cx="10" cy="8.5" r="3.2"/><path d="M4 19c.6-3 3-4.8 6-4.8 1.3 0 2.5.3 3.5.9M18 13v6M15 16h6"/>`,
 music:`<path d="M9 17.5V6l10-2v11.5"/><circle cx="6.5" cy="17.5" r="2.5"/><circle cx="16.5" cy="15.5" r="2.5"/>`,
 hide:`<path d="M3 12s3.5-6 9-6 9 6 9 6-3.5 6-9 6-9-6-9-6z"/><circle cx="12" cy="12" r="2.5"/><path d="M4 4l16 16"/>`,
 settings:`<path d="M4.5 7h8.5M17 7h2.5M4.5 17h3.5M12 17h7.5"/><circle cx="15" cy="7" r="2"/><circle cx="10" cy="17" r="2"/>`,
 close:`<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>`,
 tree:`<path d="M12 3l5 6h-2.4l3.9 5h-2.9l3.4 4.5H5L8.4 14H5.5l3.9-5H7z"/><path d="M12 18.5V21"/>`,
 supplier:`<path d="M3 7h11v9.5H3zM14 10h4l3 3v3.5h-7"/><circle cx="7" cy="17.5" r="1.8"/><circle cx="17" cy="17.5" r="1.8"/>`,
 pricing:`<path d="M4 12.5V5a1 1 0 0 1 1-1h7.5l7.5 7.5-7.5 7.5z"/><circle cx="8.5" cy="8.5" r="1.3"/>`,
 employees:`<rect x="5" y="4" width="14" height="16.5" rx="2"/><circle cx="12" cy="10" r="2.5"/><path d="M8.5 16.8c.6-1.6 2-2.4 3.5-2.4s2.9.8 3.5 2.4"/>`,
 land:`<path d="M4 6.5l5-2 6 2 5-2v13l-5 2-6-2-5 2z"/><path d="M9 4.5v13M15 6.5v13"/>`,
 analytics:`<path d="M4 20h16M7 16v-4M12 16V8M17 16v-6"/>`,
 decor:`<circle cx="12" cy="14" r="6"/><path d="M10.5 8.3V6.5h3v1.8M12 6.5V4M6.4 13c3.6 1.6 7.6 1.6 11.2 0"/>`,
 calendar:`<rect x="4" y="5.5" width="16" height="14.5" rx="2"/><path d="M4 10h16M8.5 3.5v4M15.5 3.5v4M8 14h2M14 14h2M8 17h2"/>`,
 event:`<path d="M12 3v18M4.2 7.5l15.6 9M4.2 16.5l15.6-9M10 4.6l2 1.9 2-1.9M10 19.4l2-1.9 2 1.9"/>`,
 gift:`<rect x="4" y="9" width="16" height="4" rx="1"/><path d="M5.5 13v7h13v-7M12 9v11M12 9c-1-3-5-3.5-5-1.5S10.5 9 12 9c1.5 0 5 .5 5-1.5S13 6 12 9z"/>`,
 rotate:`<path d="M19 12a7 7 0 1 1-2.05-4.95"/><path d="M19 4.5v4h-4"/>`,
 row:`<path d="M5.5 15.5l2-5 2 5zM10 15.5l2-5 2 5zM14.5 15.5l2-5 2 5zM4 19h16"/>`,
 place:`<path d="M5 12.5l4.5 4.5L19 7.5"/>`,
 returnbay:`<path d="M9 7.5L5 11.5l4 4"/><path d="M5 11.5h9.5a4.5 4.5 0 0 1 0 9H11"/>`,
 plus:`<path d="M12 5v14M5 12h14"/>`,
 minus:`<path d="M5 12h14"/>`,
 chevronleft:`<path d="M14.5 6l-6 6 6 6"/>`,
 info:`<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 8h.01"/>`
};
const iconSvg = (name, px = 96) => `<svg width="${px}" height="${px}" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><g ${ICON_STYLE}>${ICONS[name]}</g></svg>`;

// Snow strip (tileable): flat top across the full width, bumpy bottom with drips, shade 3 px below.
function snowTileSvg(w = 120, h = 26) {
  let d = `M0 1 L${w} 1 L${w} 14`; const n = 4, st = w / n; let x = w;
  for (let i = 0; i < n; i++) { const x2 = x - st, m = x - st / 2, dip = (i % 4 === 1) ? 25 : (i % 4 === 3 ? 21 : 18); d += ` Q${m.toFixed(1)} ${dip} ${x2.toFixed(1)} 14`; x = x2; }
  d += " Z";
  const drips = `<ellipse cx="${(w - st * 1.5).toFixed(1)}" cy="25" rx="2.6" ry="4.2" fill="#FFFFFF"/>`;
  return `<svg width="${w}" height="${h + 6}" viewBox="0 0 ${w} ${h + 6}" xmlns="http://www.w3.org/2000/svg"><path d="${d}" transform="translate(0 3)" fill="#C9D9E7"/><path d="${d}" fill="#FFFFFF"/>${drips}</svg>`;
}
// Rounded end of the snow strip (left; mirror for right): the Figma cap starts with "M0 13 C0 4 7 1 16 1".

// Garland tile: one swag 200x34; half bows at x=0 and x=200 so tiles join into full bows.
function garlandTileSvg(w = 200) {
  const h = 34, pine = "#3F6B4E", pine2 = "#527F5F", cran = "#B23A32"; const L = ["#F2C14E", "#C8483E", "#FFF1C9", "#E89B3C"];
  let s = ""; const steps = 20;
  for (let i = 0; i <= steps; i++) { const t = i / steps, x = t * w, y = 7 + 13 * Math.sin(Math.PI * t); s += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${i % 2 ? 7 : 8}" fill="${i % 2 ? pine2 : pine}"/>`; }
  for (let i = 1, li = 0; i < steps; i += 2) { const t = i / steps, x = t * w, y = 7 + 13 * Math.sin(Math.PI * t) + 6; s += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="3.2" fill="${L[li++ % 4]}" stroke="#7A4A20" stroke-width="0.6"/>`; }
  for (const x of [0, w]) { const y = 8; s += `<path d="M${x} ${y} L${x - 11} ${y - 7} L${x - 11} ${y + 7} Z M${x} ${y} L${x + 11} ${y - 7} L${x + 11} ${y + 7} Z" fill="${cran}" stroke="#7E2620" stroke-width="1" stroke-linejoin="round"/><path d="M${x - 2} ${y + 2} L${x - 6} ${y + 14} M${x + 2} ${y + 2} L${x + 6} ${y + 14}" stroke="${cran}" stroke-width="3" stroke-linecap="round"/><circle cx="${x}" cy="${y}" r="3.4" fill="#8E2A24"/>`; }
  return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg">${s}</svg>`;
}
module.exports = { ICONS, iconSvg, snowTileSvg, garlandTileSvg };
