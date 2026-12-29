<?php
// Receives the result and the report of a test run from GitHub Actions.
// Requirement IDs (PUB-01, SEC-01...) refer to docs/test-runs.md.
declare(strict_types=1);

const MODES = ['no-faults', 'faults'];
const REPORT_FILES = ['report', 'log'];
const MAX_BYTES = 8 * 1024 * 1024;
const RUN_URL = 'https://github.com/deneb78it/portfolio/actions/runs/';

function respond(int $status, string $message): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode(['message' => $message]);
    exit;
}

function field(string $name, string $pattern): string
{
    $value = $_POST[$name] ?? null;
    if (!is_string($value) || !preg_match($pattern, $value)) {
        respond(422, "Invalid field: $name");
    }
    return $value;
}

function removeFolder(string $folder): void
{
    foreach (REPORT_FILES as $name) {
        @unlink("$folder/$name.html");
    }
    @rmdir($folder);
}

ini_set('display_errors', '0');
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Allow: POST');
    respond(405, 'Method not allowed');
}
$config = require __DIR__ . '/../sut/api/config.php';
$key = $config['runs_key'] ?? '';
if (strlen($key) < 32) {   // no key configured: nothing is accepted
    respond(503, 'Publication is not configured');
}
if (!hash_equals($key, $_SERVER['HTTP_X_RUNS_KEY'] ?? '')) {   // SEC-01
    respond(403, 'Forbidden');
}

$mode = field('mode', '/^(' . implode('|', MODES) . ')\z/');
$run = field('run', '/^\d{1,20}\z/');
$attempt = field('attempt', '/^\d{1,4}\z/');
$result = [
    'passed' => (int) field('passed', '/^\d{1,5}\z/'),
    'failed' => (int) field('failed', '/^\d{1,5}\z/'),
    'started' => field('started', '/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ\z/'),
    'seconds' => (float) field('seconds', '/^\d{1,6}(\.\d{1,3})?\z/'),
    'folder' => "$mode-$run-$attempt",
    'url' => RUN_URL . $run,
];
foreach (REPORT_FILES as $name) {   // SEC-03: fixed names, HTML only, limited size
    $file = $_FILES[$name] ?? null;
    if (!is_array($file) || $file['error'] !== UPLOAD_ERR_OK || $file['size'] > MAX_BYTES
        || stripos((string) file_get_contents($file['tmp_name'], false, null, 0, 200), '<!doctype html') === false) {
        respond(422, "Invalid file: $name");
    }
}

// The report is saved first, then the result that points to it (REP-03, PUB-05)
$data = __DIR__ . '/data';
$folder = "$data/{$result['folder']}";
if (!is_dir($folder) && !@mkdir($folder, 0755, true)) {
    respond(500, 'The folder cannot be created');
}
foreach (REPORT_FILES as $name) {
    if (!move_uploaded_file($_FILES[$name]['tmp_name'], "$folder/$name.html")) {
        respond(500, 'The report cannot be saved');
    }
    chmod("$folder/$name.html", 0644);
}
$temporary = "$data/$mode.json.tmp";
if (file_put_contents($temporary, json_encode($result, JSON_UNESCAPED_SLASHES)) === false || !rename($temporary, "$data/$mode.json")) {
    respond(500, 'The result cannot be saved');
}
foreach (glob("$data/$mode-*", GLOB_ONLYDIR) as $old) {
    if ($old !== $folder) {
        removeFolder($old);
    }
}
respond(200, 'Published');
