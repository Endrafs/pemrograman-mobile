<?php

/**
 * Router script for `php artisan serve`.
 *
 * Laravel's default router lets PHP's built-in server serve files under
 * `public/` directly. On Flutter Web, images fetched by CanvasKit need CORS
 * headers, so storage assets (payment proofs, bus photos) get permissive
 * headers here. Production web servers should add the equivalent header for
 * `/storage/*`.
 */
$publicPath = getcwd();

$uri = urldecode(
    parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? ''
);

if (str_starts_with($uri, '/storage/')) {
    header('Access-Control-Allow-Origin: *');
    header('Access-Control-Allow-Methods: GET, HEAD, OPTIONS');
    header('Access-Control-Allow-Headers: *');

    if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
        http_response_code(204);

        return true;
    }

    $storageRoot = realpath($publicPath.'/storage');
    $file = realpath($publicPath.$uri);

    if (
        $storageRoot === false
        || $file === false
        || ! str_starts_with($file, $storageRoot.DIRECTORY_SEPARATOR)
        || ! is_file($file)
    ) {
        http_response_code(404);

        return true;
    }

    header('Content-Type: '.(mime_content_type($file) ?: 'application/octet-stream'));
    header('Content-Length: '.filesize($file));

    readfile($file);

    return true;
}

if ($uri !== '/' && file_exists($publicPath.$uri)) {
    return false;
}

$formattedDateTime = date('D M j H:i:s Y');

$requestMethod = $_SERVER['REQUEST_METHOD'];
$remoteAddress = $_SERVER['REMOTE_ADDR'].':'.$_SERVER['REMOTE_PORT'];

file_put_contents('php://stdout', "[$formattedDateTime] $remoteAddress [$requestMethod] URI: $uri\n");

require_once $publicPath.'/index.php';
