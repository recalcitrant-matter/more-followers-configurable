// npm run build: pack the mod into dist/, ready for a mod manager or the game's data folder.
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const root = __dirname, name = 'mod_more_followers_configurable', src = path.join(root, name);

const files = fs.readdirSync(src, { recursive: true }).filter(f => fs.statSync(path.join(src, f)).isFile()).sort();
const now = new Date();
const time = now.getHours() << 11 | now.getMinutes() << 5 | now.getSeconds() >> 1;
const date = now.getFullYear() - 1980 << 9 | now.getMonth() + 1 << 5 | now.getDate();
const parts = [], central = [];
let offset = 0;

for (const f of files)
{
	const entry = Buffer.from(f.replace(/\\/g, '/')), raw = fs.readFileSync(path.join(src, f)), data = zlib.deflateRawSync(raw);
	const h = Buffer.alloc(26);
	h.writeUInt16LE(20, 0); h.writeUInt16LE(0, 2); h.writeUInt16LE(8, 4); h.writeUInt16LE(time, 6); h.writeUInt16LE(date, 8);
	h.writeUInt32LE(zlib.crc32(raw), 10); h.writeUInt32LE(data.length, 14); h.writeUInt32LE(raw.length, 18); h.writeUInt16LE(entry.length, 22);
	parts.push(Buffer.from('PK\x03\x04'), h, entry, data);
	const tail = Buffer.alloc(14);
	tail.writeUInt32LE(offset, 10);
	central.push(Buffer.from('PK\x01\x02\x14\x00'), h, tail, entry);
	offset += 30 + entry.length + data.length;
}

const dir = Buffer.concat(central), end = Buffer.alloc(18);
end.writeUInt16LE(files.length, 4); end.writeUInt16LE(files.length, 6); end.writeUInt32LE(dir.length, 8); end.writeUInt32LE(offset, 12);
const out = path.join(root, 'dist', name + '.zip');
fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, Buffer.concat([...parts, dir, Buffer.from('PK\x05\x06'), end]));
console.log(out + '\n  ' + files.map(f => f.replace(/\\/g, '/')).join('\n  '));
