<?php
// Returns the works of the gallery or, with ?work=<folder>, the photos of one work.
// Requirement IDs (UPD-02, PRI-04...) refer to docs/photo.md.
declare(strict_types=1);

const EXTENSIONS = ['jpg', 'jpeg', 'png', 'webp'];

function respond(int $status, array $body): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-cache');
    echo json_encode($body, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}

/** The names of the photos in a folder of images/, in order (UPD-02). Empty if the folder is missing or not valid (PRI-04). */
function photoNames(mixed $folder): array
{
    if (!is_string($folder) || !preg_match('/^[a-z0-9]+(-[a-z0-9]+)*\z/', $folder)) {
        return [];
    }
    $path = __DIR__ . "/images/$folder";
    $names = array_filter(is_dir($path) ? scandir($path) : [], fn(string $name) => $name[0] !== '.'
        && in_array(strtolower(pathinfo($name, PATHINFO_EXTENSION)), EXTENSIONS, true) && is_file("$path/$name"));
    natcasesort($names);
    return array_values($names);
}

/** The addresses of a photo. The date of the file changes them when the photo is replaced. */
function photo(string $folder, string $name): array
{
    $address = function (string $file) use ($folder): string {
        return "images/$folder/" . implode('/', array_map('rawurlencode', explode('/', $file)))
            . '?v=' . filemtime(__DIR__ . "/images/$folder/$file");
    };
    $thumb = is_file(__DIR__ . "/images/$folder/thumbs/$name") ? "thumbs/$name" : $name;
    return ['src' => $address($name), 'thumb' => $address($thumb), 'file' => $thumb];
}

ini_set('display_errors', '0');
$works = json_decode((string) @file_get_contents(__DIR__ . '/works.json'), true);
if (!is_array($works)) {
    error_log('photo/works.json is missing or is not valid JSON');
    respond(500, ['message' => 'The works cannot be read']);
}

if (isset($_GET['work'])) {
    foreach ($works as $work) {
        $folder = $work['folder'] ?? null;
        $names = $folder === $_GET['work'] ? photoNames($folder) : [];
        if ($names) {
            $photos = array_map(function (string $name) use ($folder): array {
                $photo = photo($folder, $name);
                [$width, $height] = @getimagesize(__DIR__ . "/images/$folder/{$photo['file']}") ?: [3, 2];
                return ['src' => $photo['src'], 'thumb' => $photo['thumb'], 'width' => $width, 'height' => $height];
            }, $names);
            respond(200, ['title' => (string) ($work['title'] ?? $folder), 'photos' => $photos]);
        }
    }
    respond(404, ['message' => 'Work not found']);
}

$result = [];
foreach ($works as $work) {
    $names = photoNames($work['folder'] ?? null);
    if (!$names) {
        continue;   // the other works stay visible (UPD-04)
    }
    $cover = in_array($work['cover'] ?? null, $names, true) ? $work['cover'] : $names[0];   // UPD-03
    $photo = photo($work['folder'], $cover);
    $result[] = [
        'title' => (string) ($work['title'] ?? $work['folder']),
        'categories' => array_values(array_filter((array) ($work['categories'] ?? []), 'is_string')),
        'folder' => $work['folder'],
        'count' => count($names),
        'cover' => ['src' => $photo['src'], 'thumb' => $photo['thumb']],
    ];
}
respond(200, $result);
