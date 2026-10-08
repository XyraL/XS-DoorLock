let deviceSeq = 0;

function Device(kind, opts = {}) {
    const u = 'd' + (deviceSeq += 1);
    const LEDS = { green: '#45ff9a', red: '#ff5a4f', amber: '#ffc35c', off: '#3a3f46' };
    const led = LEDS[opts.led] || (opts.open ? LEDS.green : LEDS.red);
    switch (kind) {
        case 'keypad': {
            const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'];
            let b = '';
            keys.forEach((k, i) => {
                const x = 25 + (i % 3) * 24.5, y = 50 + Math.floor(i / 3) * 29;
                b += `<rect x="${x}" y="${y}" width="21" height="24" rx="4" fill="url(#kk${u})"/><rect x="${x}" y="${y}" width="21" height="24" rx="4" fill="none" stroke="rgba(255,255,255,.12)"/><text x="${x + 10.5}" y="${y + 16}" text-anchor="middle" font-family="Inter,Arial" font-weight="700" font-size="11" fill="#e9edf2">${k}</text>`;
            });
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="kb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#e4e7eb"/><stop offset=".5" stop-color="#a8aeb6"/><stop offset="1" stop-color="#666c75"/></linearGradient>
<linearGradient id="kk${u}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#40454d"/><stop offset="1" stop-color="#1c1f24"/></linearGradient></defs>
<rect x="13" y="4" width="94" height="172" rx="12" fill="url(#kb${u})"/><rect x="13.5" y="4.5" width="93" height="171" rx="11.5" fill="none" stroke="rgba(255,255,255,.6)"/>
<rect x="25" y="16" width="70" height="24" rx="4" fill="#0a120e"/><circle cx="36" cy="28" r="3.6" fill="${led}"/><circle cx="36" cy="28" r="7" fill="${led}" opacity=".18"/>
<text x="66" y="32.5" text-anchor="middle" font-family="monospace" font-size="12" fill="#45ff9a" opacity=".8" letter-spacing="3">····</text>${b}
<circle cx="60" cy="169" r="2.2" fill="#5b6068"/></svg>`;
        }
        case 'fingerprint':
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="fb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3a3f47"/><stop offset=".6" stop-color="#16191d"/><stop offset="1" stop-color="#0c0e10"/></linearGradient>
<radialGradient id="fg${u}" cx=".5" cy=".45" r=".6"><stop offset="0" stop-color="#4dd2ff" stop-opacity=".22"/><stop offset="1" stop-color="#4dd2ff" stop-opacity="0"/></radialGradient></defs>
<rect x="19" y="4" width="82" height="172" rx="16" fill="url(#fb${u})"/><rect x="19.5" y="4.5" width="81" height="171" rx="15.5" fill="none" stroke="rgba(255,255,255,.18)"/>
<rect x="44" y="18" width="32" height="4" rx="2" fill="${led}"/><rect x="40" y="15" width="40" height="10" rx="5" fill="${led}" opacity=".15"/>
<rect x="33" y="58" width="54" height="78" rx="27" fill="#04060a" stroke="#38404c" stroke-width="2"/><rect x="33" y="58" width="54" height="78" rx="27" fill="url(#fg${u})"/>
<g fill="none" stroke="#4dd2ff" stroke-width="2" stroke-linecap="round" opacity=".85">
<path d="M48 120c-2-5-3-10-3-15a15 15 0 0 1 30 0c0 4-.5 7-1.4 10"/><path d="M53.5 125c-1.6-5-2.4-10.4-2.4-18a8.9 8.9 0 0 1 17.8 0c0 7-1 12.6-2.8 17.6"/><path d="M60 107c0 8-.7 14-2.2 19.6"/><path d="M41 98a19.5 19.5 0 0 1 38 0"/><path d="M45 86.5a19.5 19.5 0 0 1 30 0"/></g>
<text x="60" y="160" text-anchor="middle" font-family="Inter,Arial" font-weight="600" font-size="7.5" letter-spacing="1.5" fill="rgba(255,255,255,.4)">PLACE FINGER</text></svg>`;
        case 'keycard':
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="cb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#40454e"/><stop offset=".55" stop-color="#1a1d22"/><stop offset="1" stop-color="#0d0f12"/></linearGradient></defs>
<rect x="27" y="4" width="66" height="172" rx="11" fill="url(#cb${u})"/><rect x="27.5" y="4.5" width="65" height="171" rx="10.5" fill="none" stroke="rgba(255,255,255,.16)"/>
<rect x="33" y="12" width="54" height="124" rx="7" fill="#06080b"/>
<g fill="none" stroke="#8fb4ff" stroke-width="2" stroke-linecap="round" opacity=".9"><rect x="42" y="56" width="30" height="21" rx="3"/><path d="M42 63h30"/><path d="M77 58.5a8 8 0 0 1 0 15M81 55a13 13 0 0 1 0 22"/></g>
<rect x="49" y="66.5" width="7" height="5.5" rx="1" fill="#8fb4ff" opacity=".6"/>
<rect x="41" y="148" width="38" height="5" rx="2.5" fill="${led}"/><rect x="37" y="145" width="46" height="11" rx="5.5" fill="${led}" opacity=".15"/></svg>`;
        case 'key':
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="rb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f1dc9c"/><stop offset=".5" stop-color="#b38a42"/><stop offset="1" stop-color="#6f5222"/></linearGradient>
<linearGradient id="rc${u}" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f6e6b2"/><stop offset="1" stop-color="#9a7535"/></linearGradient></defs>
<circle cx="60" cy="90" r="50" fill="url(#rb${u})"/><circle cx="60" cy="90" r="49.5" fill="none" stroke="rgba(255,255,255,.45)"/><circle cx="60" cy="90" r="38" fill="none" stroke="rgba(60,40,10,.45)" stroke-width="1.5"/>
<circle cx="60" cy="90" r="24" fill="url(#rc${u})"/><circle cx="60" cy="90" r="24" fill="none" stroke="rgba(60,40,10,.5)"/>
<path d="M57 75h6v13l3 3.5-3 3.5v10h-6v-10l-3-3.5 3-3.5z" fill="#21170a"/></svg>`;
        case 'padlock':
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="pb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f0d98f"/><stop offset=".5" stop-color="#c0943f"/><stop offset="1" stop-color="#7c5a21"/></linearGradient>
<linearGradient id="ps${u}" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8a9099"/><stop offset=".5" stop-color="#eef1f4"/><stop offset="1" stop-color="#7d838c"/></linearGradient></defs>
<path d="M37 76V46a23 23 0 0 1 46 0v30" fill="none" stroke="url(#ps${u})" stroke-width="10"/>
<rect x="22" y="70" width="76" height="96" rx="13" fill="url(#pb${u})"/><rect x="22.5" y="70.5" width="75" height="95" rx="12.5" fill="none" stroke="rgba(255,255,255,.45)"/>
${[0, 1, 2, 3].map((i) => { const x = 31 + i * 15.5; const d = ['4', '7', '1', '9'][i]; return `<rect x="${x}" y="98" width="12" height="38" rx="3" fill="#191512"/><path d="M${x} 108h12M${x} 126h12" stroke="rgba(255,255,255,.12)"/><text x="${x + 6}" y="121" text-anchor="middle" font-family="Inter,Arial" font-weight="700" font-size="11" fill="#f4ecd8">${d}</text>`; }).join('')}
<path d="M28 117h-6M98 117h-6" stroke="#ff5a4f" stroke-width="2"/></svg>`;
        case 'eye':
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="eb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3a3f47"/><stop offset=".6" stop-color="#15181c"/><stop offset="1" stop-color="#0b0d0f"/></linearGradient>
<radialGradient id="ei${u}" cx=".45" cy=".4" r=".7"><stop offset="0" stop-color="#b9a8ff"/><stop offset=".55" stop-color="#6a4dff"/><stop offset="1" stop-color="#1b1145"/></radialGradient></defs>
<rect x="19" y="4" width="82" height="172" rx="16" fill="url(#eb${u})"/><rect x="19.5" y="4.5" width="81" height="171" rx="15.5" fill="none" stroke="rgba(255,255,255,.18)"/>
<circle cx="60" cy="74" r="32" fill="#04060a" stroke="#3a414d" stroke-width="3"/><circle cx="60" cy="74" r="24" fill="none" stroke="#6a4dff" stroke-width="1.5" opacity=".6"/>
<circle cx="60" cy="74" r="15" fill="url(#ei${u})"/><circle cx="60" cy="74" r="6" fill="#05030d"/><circle cx="55" cy="68" r="3" fill="#fff" opacity=".75"/>
<rect x="44" y="132" width="32" height="4" rx="2" fill="${led}"/><rect x="40" y="129" width="40" height="10" rx="5" fill="${led}" opacity=".15"/>
<text x="60" y="160" text-anchor="middle" font-family="Inter,Arial" font-weight="600" font-size="7.5" letter-spacing="1.5" fill="rgba(255,255,255,.4)">LOOK HERE</text></svg>`;
        default:
            return `<svg viewBox="0 0 120 180" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="bb${u}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#e2e5e9"/><stop offset=".5" stop-color="#a5abb3"/><stop offset="1" stop-color="#646a73"/></linearGradient>
<radialGradient id="bi${u}" cx=".4" cy=".35" r=".75"><stop offset="0" stop-color="#4a5059"/><stop offset="1" stop-color="#15181c"/></radialGradient></defs>
<rect x="15" y="22" width="90" height="136" rx="11" fill="url(#bb${u})"/><rect x="15.5" y="22.5" width="89" height="135" rx="10.5" fill="none" stroke="rgba(255,255,255,.6)"/>
<circle cx="60" cy="82" r="30" fill="#1b1e22"/><circle cx="60" cy="82" r="26" fill="none" stroke="${led}" stroke-width="4"/><circle cx="60" cy="82" r="31" fill="none" stroke="${led}" stroke-width="6" opacity=".12"/>
<circle cx="60" cy="82" r="20" fill="url(#bi${u})"/>
<rect x="38" y="128" width="44" height="14" rx="3" fill="#15171a"/><text x="60" y="138.5" text-anchor="middle" font-family="Inter,Arial" font-weight="700" font-size="8.5" letter-spacing="2" fill="#e6e9ee">PUSH</text></svg>`;
    }
}
