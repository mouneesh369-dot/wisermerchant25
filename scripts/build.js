const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const DIST = path.join(ROOT, 'dist');

fs.rmSync(DIST, { recursive: true, force: true });
fs.mkdirSync(path.join(DIST, 'js'), { recursive: true });

for (const file of ['index.html', 'style.css', 'logo.png']) {
    fs.copyFileSync(path.join(ROOT, file), path.join(DIST, file));
}

for (const file of ['config.js', 'auth.js', 'app.js']) {
    fs.copyFileSync(path.join(ROOT, 'js', file), path.join(DIST, 'js', file));
}

console.log('Static build complete -> dist/');
