const fs = require('fs');
const path = require('path');
let yaml;
try {
  yaml = require('yaml');
} catch (err) {
  console.error('yaml パッケージが必要です。npm install を実行してください。');
  process.exit(1);
}
const { spawnSync } = require('child_process');

const args = process.argv.slice(2);
let casesPath = '';

for (let i = 0; i < args.length; i += 1) {
  const arg = args[i];
  if (arg === '--cases') {
    casesPath = args[i + 1];
    i += 1;
  }
}

if (!casesPath) {
  casesPath = 'cases.yml';
}

const resolvedCasesPath = path.resolve(casesPath);
if (!fs.existsSync(resolvedCasesPath)) {
  console.error(`cases.yml が見つかりません: ${resolvedCasesPath}`);
  process.exit(1);
}

const content = fs.readFileSync(resolvedCasesPath, 'utf8');
const data = yaml.parse(content);
if (!data || !Array.isArray(data.cases)) {
  console.error('cases.yml の形式が不正です。cases配列が必要です。');
  process.exit(1);
}

const repoRootWin = path.resolve(__dirname, '..');
const toMsysPath = (inputPath) => {
  if (!inputPath) return inputPath;
  const normalized = String(inputPath).replace(/\\/g, '/');
  const wslMatch = normalized.match(/^\/mnt\/([a-zA-Z])\/(.*)/);
  if (wslMatch) {
    return `/${wslMatch[1].toLowerCase()}/${wslMatch[2]}`;
  }
  const driveMatch = normalized.match(/^([a-zA-Z]):\/(.*)/);
  if (driveMatch) {
    return `/${driveMatch[1].toLowerCase()}/${driveMatch[2]}`;
  }
  return normalized;
};
const normalizeForBash = (inputPath) => {
  if (!inputPath) return inputPath;
  if (process.platform === 'win32') {
    return toMsysPath(inputPath);
  }
  return String(inputPath);
};

const repoRootBash = normalizeForBash(repoRootWin);
const scriptPath = `${repoRootBash}/scripts/run.sh`;

const pushViewportArgs = (argv, prefix, viewport) => {
  if (!viewport) return;
  if (viewport.width) {
    argv.push(`--${prefix}viewport-width`, String(viewport.width));
  }
  if (viewport.height) {
    argv.push(`--${prefix}viewport-height`, String(viewport.height));
  }
};

const pushOptional = (argv, flag, value) => {
  if (value === undefined || value === null || value === '') return;
  argv.push(flag, String(value));
};

for (const testCase of data.cases) {
  const caseId = testCase.id;
  if (!caseId) {
    console.error('cases.yml に id が無いケースがあります。');
    process.exit(1);
  }

  const design = testCase.design || {};
  const target = testCase.target || {};
  if (!design.type || !design.source) {
    console.error(`design の指定が不足しています: ${caseId}`);
    process.exit(1);
  }
  if (!target.url) {
    console.error(`target.url の指定が不足しています: ${caseId}`);
    process.exit(1);
  }

  const outDirWin = path.resolve(repoRootWin, 'out', caseId);
  const outDir = normalizeForBash(outDirWin);
  const runArgs = [
    scriptPath,
    '--out-dir', outDir,
    '--case-id', caseId,
    '--url', target.url,
  ];

  if (target.storageState) {
    runArgs.push('--storage-state', normalizeForBash(target.storageState));
  }

  const designType = String(design.type).toLowerCase();
  if (designType === 'svg') {
    runArgs.push('--svg', normalizeForBash(design.source));
  } else if (designType === 'figma') {
    runArgs.push('--design-url', design.source);
    if (design.storageState) {
      runArgs.push('--design-storage-state', normalizeForBash(design.storageState));
    }
  } else {
    console.error(`design.type が不正です: ${caseId}`);
    process.exit(1);
  }

  pushViewportArgs(runArgs, '', target.viewport);
  pushOptional(runArgs, '--full-page', target.fullPage);
  pushOptional(runArgs, '--wait-ms', target.waitMs);

  pushViewportArgs(runArgs, 'design-', design.viewport);
  pushOptional(runArgs, '--design-full-page', design.fullPage);
  pushOptional(runArgs, '--design-wait-ms', design.waitMs);

  const result = spawnSync('bash', runArgs, {
    cwd: repoRootWin,
    stdio: 'inherit',
  });

  if (result.status !== 0) {
    process.exit(result.status || 1);
  }
}
