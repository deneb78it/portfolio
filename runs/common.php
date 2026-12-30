<?php
// Shared by publish.php and live.php. Requirement IDs refer to docs/test-runs.md.
declare(strict_types=1);

const MODES = ['no-faults', 'faults'];
const RUN_URL = 'https://github.com/deneb78it/portfolio/actions/runs/';

function respond(int $status, string $message): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode(['message' => $message]);
    exit;
}

/** Stops the request if it is not a POST with the secret key (SEC-01). */
function requireKey(): void
{
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
        header('Allow: POST');
        respond(405, 'Method not allowed');
    }
    $config = require __DIR__ . '/../sut/api/config.php';
    $key = $config['runs_key'] ?? '';
    if (strlen($key) < 32) {   // no key configured: nothing is accepted
        respond(503, 'Publication is not configured');
    }
    if (!hash_equals($key, $_SERVER['HTTP_X_RUNS_KEY'] ?? '')) {
        respond(403, 'Forbidden');
    }
}
