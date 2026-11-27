const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const findStripBinary = (arch) => {
	const candidates = arch === 'arm64' && process.arch !== 'arm64'
		? ['aarch64-linux-gnu-strip', 'llvm-strip', 'strip']
		: ['strip', 'llvm-strip'];
	for (const bin of candidates) {
		try {
			execFileSync('which', [bin], { stdio: 'ignore' });
			return bin;
		} catch {
			// try next candidate
		}
	}
	return null;
};

const walkFiles = (dir, out = []) => {
	if (!fs.existsSync(dir)) return out;
	for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
		const fullPath = path.join(dir, entry.name);
		if (entry.isDirectory()) {
			walkFiles(fullPath, out);
		} else if (entry.isFile()) {
			out.push(fullPath);
		}
	}
	return out;
};

exports.default = async function afterPack(context) {
	if (context.electronPlatformName !== 'linux') return;

	const targetArch = context.arch === 3 ? 'arm64' : (process.env.npm_config_target_arch || process.arch);
	const unpackedDir = path.join(context.appOutDir, 'resources', 'app.asar.unpacked');
	if (!fs.existsSync(unpackedDir)) return;

	const stripBin = findStripBinary(targetArch);
	if (!stripBin) {
		console.log('[afterPack] No strip binary found, skipping debug symbol stripping.');
		return;
	}

	const files = walkFiles(unpackedDir);
	let strippedCount = 0;
	for (const file of files) {
		if (!file.endsWith('.node') && !file.endsWith('.so') && !/\.so\.\d+/.test(file)) {
			continue;
		}
		try {
			execFileSync(stripBin, ['--strip-unneeded', file], { stdio: 'ignore' });
			strippedCount++;
		} catch {
			// Ignore non-ELF or mismatched-arch files
		}
	}
	console.log(`[afterPack] Stripped debug symbols from ${strippedCount} native binaries using ${stripBin}.`);
};
