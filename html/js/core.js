const RESOURCE = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'XS-DoorLock';

function esc(value) {
    if (value === null || value === undefined) return '';
    return String(value)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

async function nui(endpoint, payload = {}) {
    try {
        const res = await fetch(`https://${RESOURCE}/${endpoint}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload),
        });
        const data = await res.json();
        return data === false ? null : data;
    } catch (e) {
        return null;
    }
}

const $ = (sel, root = document) => root.querySelector(sel);
const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));

const STROKE = 'fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"';

const Glyph = {
    key: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="7.5" cy="12" r="4"/><path d="M11.5 12h9.5M18 12v3.2M21 12v2.4"/></svg>`,
    keycard: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="3" y="6" width="18" height="12" rx="2"/><path d="M3 10h18M7 14.5h4"/></svg>`,
    keypad: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="5" y="2.5" width="14" height="19" rx="2.5"/><path d="M9 7.5h.01M12 7.5h.01M15 7.5h.01M9 11h.01M12 11h.01M15 11h.01M9 14.5h.01M12 14.5h.01M15 14.5h.01M12 18h.01" stroke-width="2.4"/></svg>`,
    padlock: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M8 10V7a4 4 0 0 1 8 0v3"/><rect x="5" y="10" width="14" height="11" rx="2.2"/><circle cx="12" cy="15.5" r="2.4"/></svg>`,
    fingerprint: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M6.6 18.4C5.7 16.6 5.3 14.5 5.3 12a6.7 6.7 0 0 1 13.4 0c0 1.6-.2 3-.5 4.2"/><path d="M9.4 20c-.7-2.1-1.1-4.6-1.1-8a3.7 3.7 0 0 1 7.4 0c0 3.1-.4 5.6-1.2 7.8"/><path d="M12 12c0 3.6-.3 6.3-1 8.8"/></svg>`,
    eye: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3.2"/></svg>`,
    button: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="4" y="4" width="16" height="16" rx="3"/><circle cx="12" cy="12" r="4.5"/></svg>`,
    single: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="6" y="3" width="12" height="18" rx="1"/><path d="M15 12h.01" stroke-width="2.4"/></svg>`,
    double: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="3" y="3" width="18" height="18" rx="1"/><path d="M12 3v18M9.6 12h.01M14.4 12h.01"/></svg>`,
    sliding: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="3" y="4" width="18" height="16" rx="1"/><path d="M10 4v16M13.5 9l3 3-3 3"/></svg>`,
    doublesliding: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="3" y="4" width="18" height="16" rx="1"/><path d="M12 4v16M8 10l-2 2 2 2M16 10l2 2-2 2"/></svg>`,
    garage: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M3 10l9-6 9 6v10H3z"/><path d="M6.5 12.5h11M6.5 15.5h11M6.5 18.5h11"/></svg>`,
    vault: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3.5"/><path d="M12 3.5v5M12 15.5v5M3.5 12h5M15.5 12h5"/></svg>`,
    barrier: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 20V9M4 11l16-5"/><path d="M8 9.8l1.5 2.4M12 8.6l1.5 2.4M16 7.4l1.5 2.4"/><path d="M2 20h5"/></svg>`,
    search: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/></svg>`,
    scan: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 8V5.5A1.5 1.5 0 0 1 5.5 4H8M16 4h2.5A1.5 1.5 0 0 1 20 5.5V8M20 16v2.5a1.5 1.5 0 0 1-1.5 1.5H16M8 20H5.5A1.5 1.5 0 0 1 4 18.5V16M4 12h16"/></svg>`,
    plus: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M12 5v14M5 12h14"/></svg>`,
    pin: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M12 21s-6.5-6-6.5-11A6.5 6.5 0 0 1 18.5 10c0 5-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/></svg>`,
    tp: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M12 3v4M12 17v4M3 12h4M17 12h4"/><circle cx="12" cy="12" r="4.5"/></svg>`,
    copy: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V5.5A1.5 1.5 0 0 0 14.5 4h-9A1.5 1.5 0 0 0 4 5.5v9A1.5 1.5 0 0 0 5.5 16H8"/></svg>`,
    trash: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/></svg>`,
    show: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="2.6"/></svg>`,
    x: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M6 6l12 12M18 6L6 18"/></svg>`,
    job: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="3" y="7" width="18" height="13" rx="2"/><path d="M9 7V5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2M3 12.5h18"/></svg>`,
    gang: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="9" cy="9" r="3.2"/><circle cx="16.5" cy="10" r="2.6"/><path d="M3.5 19.5c.6-3 2.9-4.8 5.5-4.8s4.9 1.8 5.5 4.8M14.2 15.1c2.6-.6 5.3.8 6.3 4.4"/></svg>`,
    civ: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="12" cy="8.5" r="3.6"/><path d="M5 20c.8-3.6 3.6-5.6 7-5.6s6.2 2 7 5.6"/></svg>`,
    everyone: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.5 2.6 3.6 5.4 3.6 8.5S14.5 17.9 12 20.5c-2.5-2.6-3.6-5.4-3.6-8.5S9.5 6.1 12 3.5z"/></svg>`,
    lock: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/></svg>`,
    unlock: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V7.5a4 4 0 0 1 7.6-1.7"/></svg>`,
    building: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 21V5.5L13 3v18M13 8l7 2.5V21M2.5 21h19M7.5 8h2M7.5 11.5h2M7.5 15h2M16 13.5h1M16 16.5h1"/></svg>`,
    edit: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M13.5 6.5l4 4"/></svg>`,
    more: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3"/></svg>`,
    play: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M8 5.5v13l10-6.5z"/></svg>`,
    device: `<svg viewBox="0 0 24 24" ${STROKE}><rect x="7" y="3" width="10" height="18" rx="2"/><circle cx="12" cy="9" r="2"/><path d="M10 15h4"/></svg>`,
    look: `<svg viewBox="0 0 24 24" ${STROKE}><circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3"/></svg>`,
    check: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>`,
    warn: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M12 4 2.5 20h19z"/><path d="M12 10v4M12 17h.01"/></svg>`,
    give: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M4 12h12M12 8l4 4-4 4"/><path d="M20 5v14"/></svg>`,
    refresh: `<svg viewBox="0 0 24 24" ${STROKE}><path d="M20 11a8 8 0 1 0-2.3 5.7M20 4v7h-7"/></svg>`,
};

const LOCKS = [
    { id: 'key', name: 'Key', short: 'Key', hint: 'Opens for anyone holding this door\'s key, plus everyone on the list.', strict: 'Only people on the list get in, and only with this door\'s key.' },
    { id: 'keycard', name: 'Keycard', short: 'Card', hint: 'Opens for a card made for this door or its building, plus everyone on the list.', strict: 'Only people on the list get in, and only with a card for this door or its building.' },
    { id: 'keypad', name: 'Keypad', short: 'Keypad', hint: 'Anyone with the code gets in. People on the list don\'t need it.', strict: 'Only people on the list get in, and they type the code too.' },
    { id: 'padlock', name: 'Padlock', short: 'Padlock', hint: 'A combination dial. Anyone with the combination gets in. People on the list don\'t need it.', strict: 'Only people on the list get in, and they need the combination too.' },
    { id: 'fingerprint', name: 'Fingerprint', short: 'Print', hint: 'Only people on the list. Nobody else gets in.' },
    { id: 'eye', name: 'Eye scanner', short: 'Eye', hint: 'Only people on the list. For the high-security rooms.' },
    { id: 'button', name: 'Button', short: 'Button', hint: 'People on the list press it to open. Same as most door locks.' },
];

const DOOR_TYPES = [
    { id: 'single', name: 'Single', leaves: 1 },
    { id: 'double', name: 'Double', leaves: 2 },
    { id: 'sliding', name: 'Sliding', leaves: 1, auto: true },
    { id: 'doublesliding', name: 'Double sliding', leaves: 2, auto: true },
    { id: 'garage', name: 'Garage', leaves: 1, auto: true },
    { id: 'vault', name: 'Vault', leaves: 1, turn: true, angle: -90 },
    { id: 'barrier', name: 'Barrier arm', leaves: 1, turn: true, angle: 80 },
];

const lockInfo = (id) => LOCKS.find((l) => l.id === id) || LOCKS[LOCKS.length - 1];
const typeInfo = (id) => DOOR_TYPES.find((t) => t.id === id) || DOOR_TYPES[0];

function plural(n, word) {
    return `${n} ${word}${n === 1 ? '' : 's'}`;
}
