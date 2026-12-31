<?php
// Starts a run of the tests on GitHub Actions, on request of a visitor of the page.
// Requirement IDs (STA-04, LMT-01, SEC-07...) refer to docs/test-runs.md, section 11.
declare(strict_types=1);

require __DIR__ . '/common.php';

const WORKFLOW_PATH = '/repos/deneb78it/portfolio/actions/workflows/tests.yml/dispatches';   // SEC-09
const BRANCH = 'main';
const MIN_INTERVAL = 10 * 60;   // seconds between two starts (LMT-02)
const MAX_PER_DAY = 20;         // LMT-03
const SILENCE = 3 * 60;         // seconds without updates after which a run is interrupted (LIV-09)
const TIMEOUT = 10;             // seconds to wait for GitHub

function readState(string $file): ?array
{
    $state = is_file($file) ? json_decode((string) file_get_contents($file), true) : null;
    return is_array($state) ? $state : null;
}

function isRunning(?array $live): bool
{
    return $live !== null && !in_array($live['phase'], ['finished', 'interrupted'], true)
        && time() - strtotime($live['updated']) <= SILENCE;
}

/** Asks GitHub to start the workflow. Returns the HTTP status, or 0 if GitHub did not answer. */
function startWorkflow(string $api, string $token, string $mode): int
{
    $request = curl_init($api . WORKFLOW_PATH);
    curl_setopt_array($request, [
        CURLOPT_POST => true,
        CURLOPT_POSTFIELDS => json_encode(['ref' => BRANCH, 'inputs' => ['faults' => $mode === 'faults' ? 'true' : 'false']]),
        CURLOPT_HTTPHEADER => [
            'Accept: application/vnd.github+json',
            'Authorization: Bearer ' . $token,
            'Content-Type: application/json',
            'User-Agent: portfolio-test-runs',
            'X-GitHub-Api-Version: 2022-11-28',
        ],
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => TIMEOUT,
    ]);
    return curl_exec($request) === false ? 0 : (int) curl_getinfo($request, CURLINFO_RESPONSE_CODE);
}

ini_set('display_errors', '0');
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Allow: POST');
    respond(405, 'Method not allowed');
}
// A browser never sends JSON to another site without its permission, so other sites cannot start runs through their visitors
if (!preg_match('#^application/json\s*(;|$)#i', $_SERVER['CONTENT_TYPE'] ?? '')) {
    respond(415, 'The body must be JSON');
}
$body = json_decode((string) file_get_contents('php://input', false, null, 0, 200), true, 2);
if (!is_array($body) || array_keys($body) !== ['mode'] || !in_array($body['mode'], MODES, true)) {
    respond(422, 'Invalid field: mode');
}
$config = require __DIR__ . '/../sut/api/config.php';
$token = $config['github_token'] ?? '';
if ($token === '') {
    respond(503, 'The start of the runs is not configured');
}

$data = __DIR__ . '/data';
if (!is_dir($data) && !@mkdir($data, 0755, true) && !is_dir($data)) {
    respond(500, 'The folder cannot be created');
}
$lock = fopen("$data/start.lock", 'c');   // one request at a time: the second one finds the run already queued (LMT-01)
if (!$lock || !flock($lock, LOCK_EX)) {
    respond(500, 'The state cannot be locked');
}
$live = readState("$data/live.json");
if (isRunning($live)) {
    respond(409, 'A run is already in progress');
}
$last = readState("$data/start.json");
if ($last !== null && time() < strtotime($last['next'])) {
    respond(429, 'Too many runs: try again later');
}

$now = new DateTimeImmutable('now', new DateTimeZone('Europe/Rome'));
$day = $now->format('Y-m-d');
$count = ($last !== null && $last['day'] === $day ? $last['count'] : 0) + 1;
$next = $now->getTimestamp() + MIN_INTERVAL;
if ($count >= MAX_PER_DAY) {
    $next = max($next, $now->modify('tomorrow')->getTimestamp());
}

$status = startWorkflow($config['github_api'] ?? 'https://api.github.com', $token, $body['mode']);
$started = $status >= 200 && $status < 300;
if (!$started && $status !== 0) {   // refused: it does not count (LMT-05)
    error_log("GitHub refused to start the tests: HTTP $status");
    respond(502, 'GitHub refused the request');
}
// Without an answer the run may have started anyway: it counts for the limits, but it is not shown as queued
$state = [
    'mode' => $body['mode'],
    'queued' => $started,
    'requested' => gmdate('Y-m-d\TH:i:s\Z', $now->getTimestamp()),
    'next' => gmdate('Y-m-d\TH:i:s\Z', $next),
    'day' => $day,
    'count' => $count,
    'after' => $live === null ? '' : "{$live['run']}-{$live['attempt']}",   // the run is queued until live.json shows another one
];
$file = "$data/start.json";
if (file_put_contents("$file.tmp", json_encode($state)) === false || !rename("$file.tmp", $file)) {
    error_log('The start of the run cannot be saved');
    respond(500, 'The state cannot be saved');
}
if (!$started) {
    error_log('GitHub did not answer to the start of the tests');
    respond(504, 'GitHub did not answer');
}
respond(202, 'Queued');
