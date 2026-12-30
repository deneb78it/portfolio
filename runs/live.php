<?php
// Receives the updates of a run in progress from GitHub Actions and saves its state in data/live.json.
// Requirement IDs (LIV-01, SND-05, SEC-05...) refer to docs/test-runs.md, section 10.
declare(strict_types=1);

require __DIR__ . '/common.php';

const PHASES = ['preparation', 'tests', 'publication', 'finished', 'interrupted'];   // in order of time
const STATUSES = ['running', 'passed', 'failed', 'skipped'];
const MAX_BYTES = 256 * 1024;
const MAX_TESTS = 300;
const MAX_STEPS = 100;

function check(bool $valid, string $field): void
{
    if (!$valid) {
        respond(422, "Invalid field: $field");
    }
}

function isText(mixed $value, int $max): bool
{
    return is_string($value) && mb_strlen($value) <= $max;
}

function isCount(mixed $value): bool
{
    return is_int($value) && $value >= 0 && $value <= 99999;
}

/** Only the expected fields, with the expected types and sizes (SEC-05). */
function validate(array $update): void
{
    $optional = ['total', 'tests', 'steps', 'passed', 'failed'];
    $required = ['run', 'attempt', 'mode', 'started', 'phase', 'sequence'];
    foreach ($required as $name) {
        check(array_key_exists($name, $update), $name);
    }
    check(!array_diff(array_keys($update), $required, $optional), 'unknown');
    check(is_string($update['run']) && preg_match('/^\d{1,20}\z/', $update['run']) === 1, 'run');
    check(isCount($update['attempt']), 'attempt');
    check(in_array($update['mode'], MODES, true), 'mode');
    check(is_string($update['started']) && preg_match('/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ\z/', $update['started']) === 1, 'started');
    $started = strtotime($update['started']);
    check($started !== false && $started < time() + 300, 'started');   // a date in the future would block the next runs
    check(in_array($update['phase'], PHASES, true), 'phase');
    check(isCount($update['sequence']), 'sequence');
    foreach (['total', 'passed', 'failed'] as $name) {
        check(!isset($update[$name]) || isCount($update[$name]), $name);
    }
    $steps = $update['steps'] ?? [];
    check(is_array($steps) && array_is_list($steps) && count($steps) <= MAX_STEPS, 'steps');
    foreach ($steps as $step) {
        check(isText($step, 300), 'steps');
    }
    $tests = $update['tests'] ?? [];
    check(is_array($tests) && array_is_list($tests) && count($tests) <= MAX_TESTS, 'tests');
    foreach ($tests as $test) {
        check(is_array($test) && count($test) === 3 && isText($test['name'] ?? null, 200)
            && in_array($test['status'] ?? null, STATUSES, true) && isText($test['message'] ?? null, 500), 'tests');
    }
}

/** True if the update is more recent than the saved state (SND-05). */
function isNewer(array $update, array $saved): bool
{
    if ($update['run'] !== $saved['run'] || $update['attempt'] !== $saved['attempt']) {
        return $update['started'] >= $saved['started'];
    }
    $position = fn(array $state) => [array_search($state['phase'], PHASES, true), $state['sequence']];
    return $position($update) > $position($saved);
}

ini_set('display_errors', '0');
requireKey();
$body = (string) file_get_contents('php://input', false, null, 0, MAX_BYTES + 1);
if (strlen($body) > MAX_BYTES) {
    respond(413, 'Too large');
}
$update = json_decode($body, true, 8);
if (!is_array($update)) {
    respond(400, 'The JSON body is not valid');
}
validate($update);

$data = __DIR__ . '/data';
if (!is_dir($data) && !@mkdir($data, 0755, true) && !is_dir($data)) {
    respond(500, 'The folder cannot be created');
}
$lock = fopen("$data/live.lock", 'c');   // one update at a time
if (!$lock || !flock($lock, LOCK_EX)) {
    respond(500, 'The state cannot be locked');
}
$file = "$data/live.json";
$saved = is_file($file) ? json_decode((string) file_get_contents($file), true) : null;
if (is_array($saved)) {
    if (!isNewer($update, $saved)) {
        respond(200, 'Ignored: a more recent update is already saved');
    }
    if ($update['run'] === $saved['run'] && $update['attempt'] === $saved['attempt']) {
        $update += $saved;   // the workflow sends the phase only: the tests already received stay
    }
}
$update['updated'] = gmdate('Y-m-d\TH:i:s\Z');   // time of the server, for LIV-09
$json = json_encode($update, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
if ($json === false || file_put_contents("$file.tmp", $json) === false || !rename("$file.tmp", $file)) {
    respond(500, 'The state cannot be saved');
}
respond(200, 'Saved');
