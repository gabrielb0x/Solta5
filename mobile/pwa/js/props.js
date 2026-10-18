/**
 * Scooter 5 Pro property catalog and formatting — port of webui/props.py.
 * Property keys are "siid.piid" strings (as already adopted in the current webui/static/app.js).
 */
import { decodeValue } from "./spec.js";

export const TYPES = {
  0: "BOOL", 1: "UINT8", 2: "INT8", 3: "UINT16", 4: "INT16",
  5: "UINT32", 6: "INT32", 7: "UINT64", 8: "INT64", 9: "FLOAT", 10: "STRING",
};

export const NAMES = {
  "1.1": "RIDING_MODE", "1.2": "BATTERY_LEVEL", "1.3": "REMAINING_BATTERY",
  "1.4": "VOLTAGE", "1.5": "CURRENT", "1.6": "POWER",
  "1.7": "REMAINING_MILEAGE", "1.8": "FAULT", "1.9": "CURRENT_MILEAGE",
  "2.1": "AVERAGE_SPEED", "2.2": "IS_LOCKED", "2.3": "CRUISE_IS_ON",
  "2.4": "TAIL_LIGHT_IS_ON", "2.5": "ENERGY_RECOVERY", "2.6": "TOTAL_MILEAGE",
  "2.7": "IS_RIDING", "2.8": "RIDING_TIME", "2.9": "HIGHEST_SPEED",
  "2.10": "ASR_IS_ON", "2.11": "REMAINING_MILEAGE_ALGORITHM",
  "2.12": "AUTO_LIGHT", "2.13": "TCS", "2.14": "INTELLIGENT_DOWNHILL",
  "2.15": "HILL_PARKING", "2.16": "ATMOSPHERE_LIGHT",
  "2.17": "BLUETOOTH_SEARCH_ON", "2.18": "FAKE_SHUTDOWN_STATUS",
  "3.1": "BATTERY_STATUS", "3.2": "BATTERY_TEMPERATURE",
  "3.3": "SCOOTER_TEMPERATURE", "3.4": "LOCK_WARNING", "3.5": "MILEAGE_UNIT",
  "3.6": "OOB_CODE", "3.7": "TIRE_MAINTENANCE", "3.8": "ACTIVATION_DATE",
  "3.9": "RIDING_RECORDS", "3.10": "IS_CHARGING",
  "3.11": "NUMBER_OF_CYCLES", "3.12": "SOH",
  "4.1": "PRODUCTION_DATE", "4.2": "BATTERY_SN", "4.3": "BMS_FIRMWARE_VERSION",
  "4.4": "SCOOTER_SN", "4.5": "FIRMWARE_VERSION",
  "4.6": "RESTORE_SCOOTER_SETTINGS", "4.7": "MORE_BATTERY_INFO",
  "4.8": "MORE_BATTERY_INFO_2", "4.10": "BLUETOOTH_CAR_SEARCH",
  "6.1": "LOG_1", "6.2": "LOG_2", "6.3": "LOG_3", "6.4": "LOG_4", "6.5": "LOG_5",
};

export const LABELS = {
  "1.1": "Mode", "1.2": "Charge", "1.3": "Remaining charge",
  "1.4": "Voltage", "1.5": "Current", "1.6": "Power",
  "1.7": "Range", "1.8": "Fault", "1.9": "Mileage (session)",
  "2.1": "Average speed", "2.2": "Lock", "2.3": "Cruise",
  "2.4": "Tail light", "2.5": "Regen", "2.6": "Total mileage",
  "2.7": "Motion", "2.8": "Ride time", "2.9": "Max speed",
  "2.10": "ASR", "2.11": "Range algorithm", "2.12": "Auto light",
  "2.13": "TCS", "2.14": "Smart descent", "2.15": "Hill parking",
  "2.16": "Ambient light", "2.17": "BT search", "2.18": "Fake shutdown",
  "3.1": "Battery status", "3.2": "Battery temp", "3.3": "Scooter temp",
  "3.4": "Lock alarm", "3.5": "Units", "3.6": "OOB",
  "3.7": "Tire service", "3.8": "Activation", "3.9": "Ride records",
  "3.10": "Charging", "3.11": "Charge cycles", "3.12": "Battery health",
  "4.1": "Production date", "4.2": "Battery SN", "4.3": "BMS firmware",
  "4.4": "Scooter SN", "4.5": "Firmware", "4.6": "Reset settings",
  "4.7": "Battery (detailed)", "4.8": "Battery (extreme)", "4.10": "Find scooter",
  "6.1": "Log 1", "6.2": "Log 2", "6.3": "Log 3",
  "6.4": "Log 4", "6.5": "Log 5",
};

export const UNITS = {
  VOLTAGE: [0.01, "V"], CURRENT: [1.0, "A"], POWER: [1.0, "W"],
  TOTAL_MILEAGE: [0.01, "km"], CURRENT_MILEAGE: [0.01, "km"],
  REMAINING_MILEAGE: [0.01, "km"],
  BATTERY_LEVEL: [1.0, "%"], SOH: [1.0, "%"],
  AVERAGE_SPEED: [0.01, "km/h"], HIGHEST_SPEED: [0.01, "km/h"],
  BATTERY_TEMPERATURE: [1.0, "°C"], SCOOTER_TEMPERATURE: [1.0, "°C"],
  RIDING_TIME: [1.0, "s"],
};

export const SENSITIVE = new Set(["3.6", "4.2", "4.4"]);
export const DANGEROUS_EXCLUDED = new Set(["4.6"]);

// Values/types verified by parsing setPropertys in the original plugin (not guessed).
export const WRITABLE = {
  "2.2": { type: 0, confirm: "Lock/unlock the scooter?" },
  "2.3": { type: 0 },
  "2.4": { type: 0 },
  "2.12": { type: 0 },
  "2.13": { type: 0 },
  "2.14": { type: 0 },
  "2.15": { type: 0 },
  "2.17": { type: 0 },
  "2.5": { type: 1, values: [30, 60, 90] },
  "2.16": { type: 1, values: [0, 1, 2] },
  "3.5": { type: 1, values: [1, 0] },
};

export function isWritable(key) {
  return key in WRITABLE && !DANGEROUS_EXCLUDED.has(key) && !SENSITIVE.has(key);
}

export const BOOL_PROPS = new Set([
  "2.2", "2.3", "2.4", "2.10", "2.12", "2.13", "2.14", "2.15", "2.17", "2.18", "3.10", "4.10",
]);

export const FAULT_LABELS = {
  0: "normal", 10: "dashboard communication error", 11: "controller overload",
  12: "controller error", 14: "throttle cable error", 15: "brake lever cable error",
  18: "motor error", 21: "battery communication error", 24: "battery overpressure",
  28: "controller error", 29: "controller error", 39: "battery error",
  40: "controller error", 45: "controller overheating", 50: "battery temperature error",
  52: "battery error",
};

export const ENUM_LABELS = {
  "1.1": { 11: "P — walk", 2: "D — standard", 3: "S — sport", 4: "X — performance" },
  "1.8": FAULT_LABELS,
  "2.5": { 30: "weak", 60: "middle", 90: "strong" },
  "2.7": { 0: "not moving", 1: "transition", 2: "moving" },
  "2.16": { 0: "off", 1: "on", 2: "active" },
  "3.1": { 1: "OK" },
  "3.5": { 1: "KM", 0: "MI" },
};

export const LOG_SET = [1, 2, 3, 4, 5].map((i) => [6, i]);

export const DYNAMIC_SET = [
  [3, 5],
  [1, 1], [2, 7], [2, 9], [2, 1], [1, 9], [2, 8],
  [1, 2], [3, 10], [1, 4], [1, 5], [1, 6], [3, 2], [1, 8],
];

export const STATIC_SET = [
  [1, 3], [1, 7], [2, 2], [2, 3], [2, 4], [2, 5], [2, 6],
  [2, 10], [2, 12], [2, 13], [2, 14], [2, 15], [2, 16], [2, 17], [2, 18],
  [3, 1], [3, 3], [3, 4], [3, 7], [3, 8], [3, 11], [3, 12],
  [4, 1], [4, 3], [4, 5], [4, 7], [4, 8], [4, 10],
];

function dedupePairs(pairs) {
  const seen = new Set();
  const out = [];
  for (const [s, p] of pairs) {
    const k = `${s}.${p}`;
    if (!seen.has(k)) { seen.add(k); out.push([s, p]); }
  }
  return out;
}
export const FULL_SAFE_SET = dedupePairs([...DYNAMIC_SET, ...STATIC_SET, ...LOG_SET]);

export const GROUPS = [
  { id: "ride", title: "Riding", props: [[1, 1], [2, 7], [2, 9], [2, 1], [2, 8], [1, 9], [1, 7], [2, 6]] },
  { id: "battery", title: "Battery & electrical", props: [[1, 2], [1, 3], [1, 4], [1, 5], [1, 6], [1, 8], [3, 1], [3, 2], [3, 10], [3, 11], [3, 12]] },
  { id: "functions", title: "Functions & settings", props: [[2, 2], [2, 3], [2, 4], [2, 5], [2, 10], [2, 12], [2, 13], [2, 14], [2, 15], [2, 16], [2, 17], [2, 18], [3, 4], [3, 5], [4, 10]] },
  { id: "identity", title: "Device", props: [[4, 5], [4, 3], [4, 1], [3, 8], [3, 3], [4, 7], [4, 8]] },
  { id: "logs", title: "Ride log", props: LOG_SET },
];

export const PROP_GROUPS = {};
for (const g of GROUPS) {
  for (const [s, p] of g.props) {
    const k = `${s}.${p}`;
    (PROP_GROUPS[k] = PROP_GROUPS[k] || []).push(g.id);
  }
}

export function isSafe(key) {
  return key in NAMES && !SENSITIVE.has(key) && !DANGEROUS_EXCLUDED.has(key);
}

export function unitMultiplier(mileageUnitValue) {
  const iv = Number(mileageUnitValue);
  if (!Number.isFinite(iv)) return 1.0;
  return iv !== 1 ? 0.6213712 : 1.0;
}

function isNum(v) {
  return typeof v === "number" && Number.isFinite(v);
}

/** Rough analog of Python `{v:g}` — compact notation without trailing zeros. */
function numG(v) {
  if (Number.isInteger(v)) return String(v);
  let s = v.toPrecision(6);
  if (s.includes(".")) s = s.replace(/0+$/, "").replace(/\.$/, "");
  return s;
}

function unitText(name, v, unitMult = 1.0) {
  if (!(name in UNITS) || !isNum(v)) return null;
  const [mul, unit] = UNITS[name];
  const base = v * mul;
  if (unit === "km" && unitMult !== 1.0) return `${numG(base * unitMult)} mi`;
  if (unit === "km/h" && unitMult !== 1.0) return `${numG(base * unitMult)} mph`;
  if (mul !== 1.0) return `${numG(base)} ${unit}`;
  return `${numG(v)} ${unit}`;
}

function fmtRidingTime(v) {
  if (!isNum(v) || v < 0) return String(v);
  const s = Math.trunc(v);
  const h = Math.floor(s / 3600);
  const rem = s % 3600;
  const m = Math.floor(rem / 60);
  const sec = rem % 60;
  if (h) return `${h}h ${String(m).padStart(2, "0")}m ${String(sec).padStart(2, "0")}s`;
  if (m) return `${m}m ${String(sec).padStart(2, "0")}s`;
  return `${sec} s`;
}

function fmtTire(v) {
  const s = String(v).trim();
  if (s.length >= 7 && /^\d+$/.test(s)) {
    const state = s[0] === "2" ? "off" : "on";
    const interval = parseInt(s.slice(1, 4), 10);
    const remaining = parseInt(s.slice(4, 7), 10);
    return `reminder ${state}, interval ${interval} days, remaining ${remaining} days`;
  }
  return s || "empty";
}

function fmtMoreBattery(v) {
  const s = String(v).trim().toLowerCase();
  if (s.length >= 14 && /^[0-9a-f]+$/.test(s)) {
    const energy = parseInt(s.slice(0, 6), 16) / 1000.0;
    const capacity = parseInt(s.slice(6, 10), 16);
    const deep = parseInt(s.slice(10, 14), 16);
    return `output ${energy.toFixed(2)} kWh, capacity ${numG(capacity)} Ah, deep discharges ${deep}`;
  }
  return s || "empty";
}

function fmtMoreBattery2(v) {
  const s = String(v).trim().toLowerCase();
  if (s.length >= 16 && /^[0-9a-f]+$/.test(s)) {
    const y = parseInt(s.slice(0, 2), 16);
    const mo = parseInt(s.slice(2, 4), 16);
    const d = parseInt(s.slice(4, 6), 16);
    const h = parseInt(s.slice(6, 8), 16);
    const mi = parseInt(s.slice(8, 10), 16);
    const se = parseInt(s.slice(10, 12), 16);
    const charge = parseInt(s.slice(12, 16), 16);
    if (y === 0 && mo === 0 && d === 0) return `extreme temp: no data, charging ${charge} s`;
    const p2 = (n) => String(n).padStart(2, "0");
    const p4 = (n) => String(n).padStart(4, "0");
    return `extreme temp: ${p4(y)}-${p2(mo)}-${p2(d)} ${p2(h)}:${p2(mi)}:${p2(se)}, charging ${charge} s`;
  }
  return s || "empty";
}

export function rideRecords(v, unitMult = 1.0) {
  const s = String(v).trim();
  const out = [];
  for (let i = 0; i + 16 <= s.length; i += 16) {
    const chunk = s.slice(i, i + 16);
    const dur = parseInt(chunk.slice(0, 4), 10) / 10.0;
    const dist = (parseInt(chunk.slice(4, 8), 10) / 10.0) * unitMult;
    const avg = (parseInt(chunk.slice(8, 12), 10) / 10.0) * unitMult;
    const top = (parseInt(chunk.slice(12, 16), 10) / 10.0) * unitMult;
    if ([dur, dist, avg, top].some(Number.isNaN)) continue;
    if (dur === 0 && dist === 0 && avg === 0 && top === 0) continue;
    const dunit = unitMult !== 1.0 ? "mi" : "km";
    const sunit = unitMult !== 1.0 ? "mph" : "km/h";
    let dtxt;
    if (dur >= 60) {
      const h = Math.floor(Math.round(dur) / 60);
      const rem = Math.round(dur) % 60;
      dtxt = `${h}h ${String(rem).padStart(2, "0")}m`;
    } else {
      dtxt = `${Math.trunc(dur)} min`;
    }
    out.push({
      dur: dtxt, dist: `${dist.toFixed(1)} ${dunit}`,
      avg: `${avg.toFixed(1)} ${sunit}`, top: `${top.toFixed(1)} ${sunit}`,
    });
  }
  return out;
}

/** Safe human-readable view of one property (secrets are masked). */
export function formatProperty(siid, piid, tcode, val, unitMult = 1.0) {
  const key = `${siid}.${piid}`;
  const name = NAMES[key] || "?";
  const base = {
    key, siid, piid, name,
    type: TYPES[tcode] || `type${tcode}`, secret: false,
    raw: null, text: "empty", groups: PROP_GROUPS[key] || [],
  };

  if (SENSITIVE.has(key)) {
    base.secret = true;
    base.text = val && val.length ? `hidden (${val.length} bytes)` : "hidden";
    return base;
  }

  if (!val || !val.length) return base;

  const v = decodeValue(tcode, val);
  base.raw = Array.from(val.slice(0, 64)).map((b) => b.toString(16).padStart(2, "0")).join("");
  if (isNum(v)) {
    if (name in UNITS) {
      const [mul, unit] = UNITS[name];
      base.num = v * mul * (unit === "km" || unit === "km/h" ? unitMult : 1.0);
    } else {
      base.num = v;
    }
  }

  let text;
  if (key === "3.7") text = fmtTire(v);
  else if (key === "4.7") text = fmtMoreBattery(v);
  else if (key === "4.8") text = fmtMoreBattery2(v);
  else if (siid === 6 && piid >= 1 && piid <= 5) {
    const recs = rideRecords(v, unitMult);
    base.rides = recs;
    text = recs.length ? `${recs.length} ride(s)` : "empty";
  } else if (key === "2.8") text = fmtRidingTime(v);
  else if (key in ENUM_LABELS) {
    const label = ENUM_LABELS[key][v];
    text = label !== undefined ? `${label} (raw ${v})` : String(v);
  } else if (BOOL_PROPS.has(key)) {
    const iv = Number(v);
    text = Number.isFinite(iv) ? (iv ? "on" : "off") : String(v);
  } else {
    const ut = unitText(name, v, unitMult);
    text = ut !== null ? ut : (isNum(v) ? numG(v) : String(v));
  }

  base.text = text;
  return base;
}
