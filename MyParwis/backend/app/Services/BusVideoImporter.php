<?php

namespace App\Services;

use App\Models\Bus;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

class BusVideoImporter
{
    public const MAX_BYTES = 50 * 1024 * 1024;

    /**
     * Unduh video dari URL admin ke penyimpanan lokal agar dapat diputar
     * otomatis sebagai hero tanpa tombol play.
     */
    public function import(Bus $bus, bool $replace = false): bool
    {
        $url = $this->directVideoUrl($bus->video_url);
        if ($url === null) {
            return false;
        }

        if (! $replace && $bus->video_path && Storage::disk('public')->exists($bus->video_path)) {
            return false;
        }

        try {
            $response = Http::withHeaders([
                'User-Agent' => 'Mozilla/5.0 (MyParwis video importer)',
                'Accept' => 'video/mp4,video/webm,*/*',
            ])->timeout(60)->get($url);
        } catch (Throwable) {
            return false;
        }

        if (! $response->successful()) {
            return false;
        }

        $body = $response->body();
        if ($body === '' || strlen($body) > self::MAX_BYTES) {
            return false;
        }

        $extension = $this->detectExtension($body);
        if ($extension === null) {
            return false;
        }

        $path = 'bus-videos/'.Str::random(40).'.'.$extension;
        if (! Storage::disk('public')->put($path, $body)) {
            return false;
        }

        $oldPath = $bus->video_path;
        // saveQuietly menghindari event saved yang akan memicu impor berulang.
        $bus->forceFill(['video_path' => $path])->saveQuietly();

        if ($replace && $oldPath && $oldPath !== $path) {
            Storage::disk('public')->delete($oldPath);
        }

        return true;
    }

    /**
     * Ubah tautan Google Drive atau tautan berkas video langsung menjadi URL
     * yang dapat diunduh. Tautan lain (YouTube, Drive folder, dll.) null.
     */
    public function directVideoUrl(?string $raw): ?string
    {
        $url = trim((string) $raw);
        if ($url === '' || ! filter_var($url, FILTER_VALIDATE_URL)) {
            return null;
        }

        $scheme = strtolower((string) parse_url($url, PHP_URL_SCHEME));
        if (! in_array($scheme, ['http', 'https'], true)) {
            return null;
        }

        $host = strtolower((string) parse_url($url, PHP_URL_HOST));
        $path = (string) parse_url($url, PHP_URL_PATH);
        $query = [];
        parse_str((string) parse_url($url, PHP_URL_QUERY), $query);

        if ($this->isDriveHost($host)) {
            $id = null;
            if (preg_match('~/file/d/([A-Za-z0-9_-]+)~', $path, $matches) === 1) {
                $id = $matches[1];
            } elseif (isset($query['id']) && is_string($query['id'])) {
                $id = $query['id'];
            }

            if ($id !== null && preg_match('/^[A-Za-z0-9_-]+$/', $id) === 1) {
                return 'https://drive.usercontent.google.com/download?id='.$id.'&export=download';
            }

            return null;
        }

        $extension = strtolower(pathinfo($path, PATHINFO_EXTENSION));
        if (in_array($extension, ['mp4', 'webm'], true)) {
            return $url;
        }

        return null;
    }

    private function isDriveHost(string $host): bool
    {
        return $host === 'drive.google.com'
            || $host === 'docs.google.com'
            || $host === 'drive.usercontent.google.com';
    }

    private function detectExtension(string $body): ?string
    {
        if (str_starts_with($body, "\x1A\x45\xDF\xA3")) {
            return 'webm';
        }

        if (strlen($body) >= 12 && substr($body, 4, 4) === 'ftyp') {
            return 'mp4';
        }

        return null;
    }
}
