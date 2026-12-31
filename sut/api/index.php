<?php
// SUT API, described in openapi.yaml. Requirement IDs (EXP-01, FLT-01...) refer to docs/sut.md.
// Money is handled in integer cents, to avoid rounding errors.
declare(strict_types=1);

const LIMIT_MIN = 50000;
const LIMIT_MAX = 300000;
const EXPENSE_MIN = 500;
const EXPENSE_MAX = 15000;
const BATCH = 5;
const PAGE_SIZE = 10;
const BLOCK_REASONS = ['stolen', 'damaged', 'lost'];
// Fixed sample rates: EUR cents for 100 units (DAT-06)
const RATES = ['EUR' => 100, 'USD' => 92, 'GBP' => 117, 'CHF' => 105];
const MERCHANTS = ['Demo Supermarket', 'Sample Coffee', 'Fake Books', 'Mock Pharmacy', 'Placeholder Travel',
    'Test Electronics', 'Example Restaurant', 'Dummy Fuel Station', 'Fictional Cinema', 'Acme Hardware'];

// The endpoints. Full URL, for example: http://localhost:8080/sut/api/index.php/limit
const ENDPOINTS = [
    'GET /state',            // card, limit, total and balance
    'GET /expenses',         // list with filters, sorting and pages
    'POST /generate',        // add up to 5 random expenses
    'POST /limit',           // change the monthly limit
    'POST /restore-limit',   // restore the maximum limit
    'POST /block',           // block the card
    'POST /unblock',         // unblock the card
    'POST /fault',           // turn fault insertion on or off
    'POST /reset',           // restore the initial data
];

final class ApiError extends Exception
{
    public function __construct(public int $status, public string $errorCode, string $message)
    {
        parent::__construct($message);
    }
}

function respond(int $status, array $body): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    header('X-Content-Type-Options: nosniff');
    echo json_encode($body, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
    exit;
}

function cents(string|int $decimal): int
{
    [$units, $fraction] = explode('.', (string) $decimal) + [1 => ''];
    return (int) $units * 100 + (int) str_pad($fraction, 2, '0');
}

function money(int $cents): string
{
    return sprintf('%s%d.%02d', $cents < 0 ? '-' : '', intdiv(abs($cents), 100), abs($cents) % 100);
}

function query(string $sql, array $params = []): PDOStatement
{
    global $db;
    $statement = $db->prepare($sql);
    $statement->execute($params);
    return $statement;
}

function currentTime(array $card): DateTimeImmutable
{
    return new DateTimeImmutable($card['test_now'] ?? 'now');
}

function monthStart(array $card): DateTimeImmutable
{
    return currentTime($card)->modify('first day of this month')->setTime(0, 0);
}

function loadCard(string $hash): array|false
{
    return query('SELECT * FROM cards WHERE session_hash = ? FOR UPDATE', [$hash])->fetch();
}

/** The real total, never affected by faults: used to enforce the limits. */
function realTotal(array $card): int
{
    return cents(query('SELECT COALESCE(SUM(value_eur), 0) FROM expenses WHERE card_id = ?', [$card['id']])->fetchColumn());
}

function addExpenses(array $card): int
{
    $total = realTotal($card);
    $limit = cents($card['current_limit']);
    $count = (int) query('SELECT COUNT(*) FROM expenses WHERE card_id = ?', [$card['id']])->fetchColumn();
    $random = new Random\Randomizer($card['test_seed'] === null
        ? new Random\Engine\Secure()
        : new Random\Engine\Mt19937((int) $card['test_seed'] + $count));
    $from = monthStart($card)->getTimestamp();
    $to = currentTime($card)->getTimestamp();

    for ($added = 0; $added < BATCH && $limit - $total >= EXPENSE_MIN; $added++) {
        $target = $random->getInt(EXPENSE_MIN, min(EXPENSE_MAX, $limit - $total));
        $currency = array_keys(RATES)[$random->getInt(0, count(RATES) - 1)];
        // Rounding the amount down keeps the value within the balance
        $amount = intdiv($target * 100, RATES[$currency]);
        $value = intdiv($amount * RATES[$currency] + 50, 100);
        query('INSERT INTO expenses (card_id, merchant, spent_at, amount, currency, value_eur) VALUES (?, ?, ?, ?, ?, ?)', [
            $card['id'],
            MERCHANTS[$random->getInt(0, count(MERCHANTS) - 1)],
            date('Y-m-d H:i:s', $random->getInt($from, $to)),
            money($amount), $currency, money($value),
        ]);
        $total += $value;
    }
    return $added;
}

/** Finds the visitor's card, or creates it with the initial data (DAT-04, DAT-08). */
function visitorCard(): array
{
    $session = $_COOKIE['sut_session'] ?? '';
    $card = is_string($session) && preg_match('/^[0-9a-f]{64}$/', $session) ? loadCard(hash('sha256', $session)) : false;
    if (!$card) {
        query('DELETE FROM cards WHERE last_seen < ? ORDER BY last_seen LIMIT 50', [date('Y-m-d H:i:s', time() - 86400)]);
        $session = bin2hex(random_bytes(32));
        query('INSERT INTO cards (session_hash, token, masked_number, holder, current_limit, last_seen) VALUES (?, ?, ?, ?, ?, ?)', [
            hash('sha256', $session), 'tok_' . bin2hex(random_bytes(12)), '**** **** **** 1234', 'Jane Sample',
            money(LIMIT_MAX), date('Y-m-d H:i:s'),
        ]);
        setcookie('sut_session', $session, [
            'path' => rtrim(dirname($_SERVER['SCRIPT_NAME']), '/') . '/',
            'httponly' => true, 'samesite' => 'Lax', 'secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
        ]);
        $card = loadCard(hash('sha256', $session));
    }
    query('UPDATE cards SET last_seen = ? WHERE id = ?', [date('Y-m-d H:i:s'), $card['id']]);
    // Current month only, and never an empty list (EXP-01, EXP-02)
    query('DELETE FROM expenses WHERE card_id = ? AND spent_at < ?', [$card['id'], monthStart($card)->format('Y-m-d H:i:s')]);
    if (!query('SELECT 1 FROM expenses WHERE card_id = ? LIMIT 1', [$card['id']])->fetchColumn()) {
        addExpenses($card);
    }
    return $card;
}

function state(array $card): array
{
    $real = realTotal($card);
    $limit = cents($card['current_limit']);
    $shown = $real;
    if ($card['fault']) { // F-01: the most recent expense is left out of the total
        $shown -= cents(query('SELECT value_eur FROM expenses WHERE card_id = ? ORDER BY spent_at DESC, id DESC LIMIT 1', [$card['id']])->fetchColumn());
    }
    $stopped = match (true) {
        $card['status'] === 'blocked' => 'The card is blocked.',
        $limit - $real < EXPENSE_MIN => 'The balance is below 5.00 EUR.',
        default => null,
    };
    return [
        'card' => [
            'token' => $card['token'],
            'masked_number' => $card['masked_number'],
            'holder' => $card['holder'],
            'status' => $card['status'],
            'status_reason' => $card['status_reason'],
        ],
        'limit' => ['current' => money($limit), 'min' => money(LIMIT_MIN), 'max' => money(LIMIT_MAX)],
        'total' => money($shown),
        'balance' => money($limit - $shown),
        'generation' => ['enabled' => $stopped === null, 'reason' => $stopped],
        'fault' => (bool) $card['fault'],
        'period' => ['from' => monthStart($card)->format('Y-m-d'), 'to' => currentTime($card)->format('Y-m-d')],
    ];
}

function dateParam(string $name): ?string
{
    $value = textParam($name);
    if ($value === '') {
        return null;
    }
    $date = DateTimeImmutable::createFromFormat('!Y-m-d', $value);
    if (!$date || $date->format('Y-m-d') !== $value) {
        throw new ApiError(422, 'invalid_date', 'Enter a valid date.');
    }
    return $value;
}

function textParam(string $name, string $default = ''): string
{
    $value = $_GET[$name] ?? $default;
    return is_string($value) ? trim($value) : $default;
}

function expenses(array $card): array
{
    $columns = ['merchant' => 'merchant', 'date' => 'spent_at', 'amount' => 'amount', 'currency' => 'currency', 'value_eur' => 'value_eur'];
    $sort = textParam('sort', 'date');
    $direction = textParam('direction', 'desc');
    if (!isset($columns[$sort]) || !in_array($direction, ['asc', 'desc'], true)) {
        throw new ApiError(422, 'invalid_sort', 'Unknown sort column or direction.');
    }
    if ($card['fault'] && $sort === 'date') { // F-02: the direction is ignored
        $direction = 'desc';
    }

    $where = 'card_id = ?';
    $params = [$card['id']];
    if (($merchant = textParam('merchant')) !== '') {
        $where .= " AND merchant LIKE ? ESCAPE '!'";
        $params[] = '%' . strtr($merchant, ['!' => '!!', '%' => '!%', '_' => '!_']) . '%';
    }
    if (($currency = textParam('currency')) !== '') {
        $where .= ' AND currency = ?';
        $params[] = $currency;
    }
    $from = dateParam('from');
    $to = dateParam('to');
    if ($from && $to && $from > $to) {
        throw new ApiError(422, 'invalid_date_range', 'The start date must not be after the end date.');
    }
    if ($from) {
        $where .= ' AND spent_at >= ?';
        $params[] = "$from 00:00:00";
    }
    if ($to) {
        $where .= ' AND spent_at <= ?';
        $params[] = "$to 23:59:59";
    }

    $count = (int) query("SELECT COUNT(*) FROM expenses WHERE $where", $params)->fetchColumn();
    $pages = max(1, (int) ceil($count / PAGE_SIZE));
    $page = min($pages, max(1, (int) textParam('page', '1')));
    $rows = query("SELECT id, merchant, spent_at AS date, amount, currency, value_eur FROM expenses WHERE $where
        ORDER BY {$columns[$sort]} $direction, id $direction LIMIT " . PAGE_SIZE . ' OFFSET ' . ($page - 1) * PAGE_SIZE, $params)->fetchAll();
    return ['items' => $rows, 'page' => $page, 'pages' => $pages, 'count' => $count];
}

/** Rejects a change or a restore of the limit while the card is blocked, before any other check (LIM-09). */
function requireActiveCardForLimit(array $card): void
{
    if ($card['status'] === 'blocked') {
        throw new ApiError(409, 'card_blocked', 'The card is blocked. Unblock it to change the limit.');
    }
}

function changeLimit(array $card, mixed $input): void
{
    requireActiveCardForLimit($card);
    $text = is_string($input) || is_int($input) || is_float($input) ? trim((string) $input) : '';
    if (!preg_match('/^\d{1,8}(\.\d{1,2})?$/', $text)) {
        throw new ApiError(422, 'invalid_limit', 'Enter a valid amount, for example 1500.00.');
    }
    $limit = cents($text);
    if ($limit > LIMIT_MAX) {
        throw new ApiError(422, 'limit_above_maximum', 'The limit cannot be higher than ' . number_format(LIMIT_MAX / 100, 2) . ' EUR.');
    }
    if ($limit < LIMIT_MIN) {
        throw new ApiError(422, 'limit_below_minimum', 'The limit cannot be lower than ' . number_format(LIMIT_MIN / 100, 2) . ' EUR.');
    }
    if ($limit < realTotal($card)) {
        throw new ApiError(422, 'limit_below_total', 'The limit cannot be lower than the total expenses.');
    }
    if (!$card['fault']) { // F-03: the change is accepted but not saved
        query('UPDATE cards SET current_limit = ? WHERE id = ?', [money($limit), $card['id']]);
    }
}

function blockCard(array $card, mixed $reason): void
{
    if ($card['status'] === 'blocked') {
        throw new ApiError(409, 'already_blocked', 'The card is already blocked.');
    }
    if (!in_array($reason, BLOCK_REASONS, true)) {
        throw new ApiError(422, 'reason_required', 'Select a reason: stolen, damaged or lost.');
    }
    if (!$card['fault']) { // F-04: the block is accepted but not saved
        query("UPDATE cards SET status = 'blocked', status_reason = ? WHERE id = ?", [$reason, $card['id']]);
    }
}

function unblockCard(array $card, mixed $reason): void
{
    if ($card['status'] === 'active') {
        throw new ApiError(409, 'already_active', 'The card is already active.');
    }
    $reason = is_string($reason) ? trim($reason) : '';
    if ($reason === '' || mb_strlen($reason) > 200) {
        throw new ApiError(422, 'reason_required', 'Enter a reason, up to 200 characters.');
    }
    query("UPDATE cards SET status = 'active', status_reason = ? WHERE id = ?", [$reason, $card['id']]);
}

/** Restores the initial data. In test mode the random seed and the date can be set (DAT-07). */
function resetCard(array $card, array $input): void
{
    global $config;
    $seed = $input['seed'] ?? null;
    $now = $input['now'] ?? null;
    if (($seed !== null || $now !== null) && !$config['test_mode']) {
        throw new ApiError(403, 'test_mode_only', 'Seed and date can be set in test mode only.');
    }
    if ($seed !== null && (!is_int($seed) || $seed < 0 || $seed > 1000000)) {
        throw new ApiError(422, 'invalid_seed', 'The seed must be an integer between 0 and 1000000.');
    }
    if ($now !== null) {
        $date = is_string($now) ? DateTimeImmutable::createFromFormat('!Y-m-d H:i:s', $now) : false;
        if (!$date || $date->format('Y-m-d H:i:s') !== $now) {
            throw new ApiError(422, 'invalid_date', 'The date must have the format YYYY-MM-DD HH:MM:SS.');
        }
    }
    query("UPDATE cards SET status = 'active', status_reason = NULL, current_limit = ?, fault = 0, test_seed = ?, test_now = ? WHERE id = ?",
        [money(LIMIT_MAX), $seed, $now, $card['id']]);
    query('DELETE FROM expenses WHERE card_id = ?', [$card['id']]);
    addExpenses(loadCard($card['session_hash']));
}

function handle(): array
{
    $path = '/' . trim($_SERVER['PATH_INFO'] ?? '', '/');   // the part of the URL after index.php
    $endpoint = $_SERVER['REQUEST_METHOD'] . ' ' . $path;    // for example "POST /limit"
    if (!in_array($endpoint, ENDPOINTS, true)) {
        foreach (['GET', 'POST'] as $method) {
            if (in_array("$method $path", ENDPOINTS, true)) {
                header("Allow: $method");
                throw new ApiError(405, 'method_not_allowed', 'Method not allowed.');
            }
        }
        throw new ApiError(404, 'not_found', 'Unknown operation.');
    }
    $input = [];
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        if (!str_starts_with($_SERVER['CONTENT_TYPE'] ?? '', 'application/json')) {
            throw new ApiError(415, 'json_required', 'Send the data as JSON.');
        }
        $input = json_decode((string) file_get_contents('php://input'), true);
        if (!is_array($input)) {
            throw new ApiError(400, 'invalid_json', 'The JSON body is not valid.');
        }
    }

    $card = visitorCard();
    if ($endpoint === 'GET /expenses') {
        return expenses($card);
    }
    $extra = [];
    switch ($endpoint) {
        case 'POST /generate':
            $stopped = state($card)['generation']['reason'];
            if ($stopped !== null) {
                throw new ApiError(409, 'generation_disabled', $stopped);
            }
            $extra = ['added' => addExpenses($card)];
            break;
        case 'POST /limit':
            changeLimit($card, $input['limit'] ?? null);
            break;
        case 'POST /restore-limit':
            requireActiveCardForLimit($card);
            query('UPDATE cards SET current_limit = ? WHERE id = ?', [money(LIMIT_MAX), $card['id']]);
            break;
        case 'POST /block':
            blockCard($card, $input['reason'] ?? null);
            break;
        case 'POST /unblock':
            unblockCard($card, $input['reason'] ?? null);
            break;
        case 'POST /fault':
            if (!is_bool($input['enabled'] ?? null)) {
                throw new ApiError(422, 'invalid_fault', 'The field "enabled" must be true or false.');
            }
            query('UPDATE cards SET fault = ? WHERE id = ?', [(int) $input['enabled'], $card['id']]);
            break;
        case 'POST /reset':
            resetCard($card, $input);
            break;
    }
    return state(loadCard($card['session_hash'])) + $extra;
}

date_default_timezone_set('Europe/Rome');
ini_set('display_errors', '0');
try {
    $config = require __DIR__ . '/config.php';
    $db = new PDO("mysql:host={$config['host']};dbname={$config['name']};charset=utf8mb4", $config['user'], $config['password'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
    $db->beginTransaction();
    $result = handle();
    $db->commit();
    respond(200, $result);
} catch (ApiError $e) {
    // A rejected request changes nothing, but a card created by this request is kept
    if (isset($db) && $db->inTransaction()) {
        $db->commit();
    }
    respond($e->status, ['error' => ['code' => $e->errorCode, 'message' => $e->getMessage()]]);
} catch (Throwable $e) {
    if (isset($db) && $db->inTransaction()) {
        $db->rollBack();
    }
    error_log((string) $e);
    respond(500, ['error' => ['code' => 'server_error', 'message' => 'Something went wrong. Please try again.']]);
}
