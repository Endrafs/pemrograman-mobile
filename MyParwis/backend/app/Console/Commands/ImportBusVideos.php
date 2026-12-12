<?php

namespace App\Console\Commands;

use App\Models\Bus;
use App\Services\BusVideoImporter;
use Illuminate\Console\Command;

class ImportBusVideos extends Command
{
    protected $signature = 'buses:import-videos {--id= : ID PO Bus tertentu}';

    protected $description = 'Unduh video dari URL admin (Google Drive/MP4) ke penyimpanan lokal';

    public function handle(BusVideoImporter $importer): int
    {
        $query = Bus::query();

        $id = $this->option('id');
        if ($id !== null && $id !== '') {
            $query->whereKey($id);
        }

        $imported = 0;
        foreach ($query->get() as $bus) {
            if (! $importer->import($bus)) {
                continue;
            }

            $this->info("Video {$bus->name} diimpor ke {$bus->video_path}.");
            $imported++;
        }

        $this->info("Selesai. {$imported} video diimpor.");

        return self::SUCCESS;
    }
}
