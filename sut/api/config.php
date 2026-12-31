<?php
// Settings come from environment variables (Docker, GitHub runner) or, on the
// hosting, from sut-config.php. That file is not in the repository. It stays outside the
// public folder if possible, otherwise in this folder, where .htaccess blocks it.
declare(strict_types=1);

if (getenv('SUT_DB_HOST') !== false) {
    return [
        'host' => getenv('SUT_DB_HOST'),
        'name' => getenv('SUT_DB_NAME'),
        'user' => getenv('SUT_DB_USER'),
        'password' => getenv('SUT_DB_PASSWORD'),
        'test_mode' => getenv('SUT_TEST_MODE') === '1',
        'runs_key' => getenv('SUT_RUNS_KEY') ?: '',   // for runs/publish.php and runs/live.php
        'github_token' => getenv('SUT_GITHUB_TOKEN') ?: '',   // for runs/start.php
        'github_api' => getenv('SUT_GITHUB_API') ?: 'https://api.github.com',   // another address only to try the page locally
    ];
}
$outside = dirname($_SERVER['DOCUMENT_ROOT']) . '/sut-config.php';
return require is_file($outside) ? $outside : __DIR__ . '/sut-config.php';
