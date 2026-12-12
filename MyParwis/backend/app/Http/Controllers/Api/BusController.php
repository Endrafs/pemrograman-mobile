<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BusResource;
use App\Models\Bus;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class BusController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $buses = Bus::query()
            ->active()
            ->with(['photos', 'primaryPhoto'])
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->trim().'%';
                $query->where(function (Builder $query) use ($search): void {
                    $query->where('name', 'like', $search)
                        ->orWhere('plate_number', 'like', $search)
                        ->orWhere('address', 'like', $search);
                });
            })
            ->when($request->filled('category'), fn (Builder $query) => $query->where('category', $request->string('category')))
            ->when($request->filled('min_capacity'), fn (Builder $query) => $query->where('capacity', '>=', $request->integer('min_capacity')))
            ->when($request->filled('max_capacity'), fn (Builder $query) => $query->where('capacity', '<=', $request->integer('max_capacity')))
            ->when($request->filled('min_price'), fn (Builder $query) => $query->where('price_per_day', '>=', $request->float('min_price')))
            ->when($request->filled('max_price'), fn (Builder $query) => $query->where('price_per_day', '<=', $request->float('max_price')))
            ->orderBy('sort_order')
            ->orderBy('name')
            ->get();

        return BusResource::collection($buses);
    }

    public function show(Bus $bus): BusResource
    {
        abort_unless($bus->status === Bus::STATUS_ACTIVE, 404);

        $bus->load(['photos', 'primaryPhoto']);

        return new BusResource($bus);
    }
}
