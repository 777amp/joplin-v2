const fs = require('fs');
const path = require('path');
const os = require('os');
const sha512 = require('js-sha512');
const distDirName = 'dist';
const distPath = path.join(__dirname, distDirName);

const generateChecksumFiles = () => {
	if (os.platform() !== 'linux') {
		return [];
	}

	const generated = [];
	const files = fs.readdirSync(distPath);
	for (const filename of files) {
		if (!filename.endsWith('.deb') && !filename.endsWith('.AppImage')) {
			continue;
		}
		const artifactPath = path.join(distPath, filename);
		const artifactContent = fs.readFileSync(artifactPath);
		const checksum = sha512.sha512(artifactContent);

		const sha512FilePath = path.join(distPath, `${filename}.sha512`);
		fs.writeFileSync(sha512FilePath, checksum);

		const sha512sumFilePath = path.join(distPath, `${filename}.sha512sum`);
		fs.writeFileSync(sha512sumFilePath, `${checksum}  ${filename}\n`);

		generated.push(sha512FilePath, sha512sumFilePath);
	}

	if (generated.length === 0) {
		throw new Error('No Linux .deb or .AppImage artifacts found in dist/!');
	}

	return generated;
};

const mainHook = () => {
	return generateChecksumFiles();
};

exports.default = mainHook;
