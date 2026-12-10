<?php

namespace App\Http\Controllers\Api\Admin\Concerns;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

trait BulkDeletesRecords
{
    private function bulkDelete(Request $request, string $model, string $label): JsonResponse
    {
        $data = $request->validate([
            'ids' => ['required', 'array', 'min:1', 'max:200'],
            'ids.*' => ['integer', 'distinct'],
        ]);

        $deleted = $model::query()
            ->whereIn('id', $data['ids'])
            ->delete();

        return response()->json([
            'message' => $deleted.' '.$label.' deleted successfully.',
            'deleted' => $deleted,
        ]);
    }
}
