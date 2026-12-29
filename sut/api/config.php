<?php
// Settings come from environment variables (Docker, GitHub runner) or, on the
// hosting, from sut-config.php: a file outside the public folder and the repository.
declare(strict_types=1);

if (getenv('SUT_DB_HOST') !== false) {
    return [
        'host' => getenv('SUT_DB_HOST'),
        'name' => getenv('SUT_DB_NAME'),
        'user' => getenv('SUT_DB_USER'),
        'password' => getenv('SUT_DB_PASSWORD'),
        'test_mode' => getenv('SUT_TEST_MODE') === '1',
    ];
}
return require dirname($_SERVER['DOCUMENT_ROOT']) . '/sut-config.php';
