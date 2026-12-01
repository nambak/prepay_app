<?php

namespace App\Http\Controllers;

use App\Http\Resources\SavedListResource;
use App\Http\Resources\SavedStoreResource;
use App\Models\SavedList;
use App\Models\Store;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class SavedStoreController extends Controller
{
    /**
     * 저장한 가게: 내 리스트(기본 리스트 먼저), 담은 가게(처음 담은 시각이 늦은 순), 리스트 상한
     *
     * @return array <string, mixed>
     */
    public function index(Request $request): array
    {
        /** @var User $user */
        $user = $request->user();
        $user->defaultSavedList();

        $lists = $user->savedLists()
            ->withCount('stores')
            ->orderByDesc('is_default')
            ->orderBy('id')
            ->get();
        $stores = Store::savedBy($user)->with('chargeProducts')->get();

        return [
            'lists' => SavedListResource::collection($lists),
            'stores' => SavedStoreResource::collection($stores),
            'limits' => [
                'name_length' => SavedList::NAME_LENGTH,
                'list_count' => SavedList::LIST_COUNT,
            ],
        ];
    }

    /**
     * 가게를 담을 내 리스트를 통째로 정한다. list_ids가 빈 배열이면 저장 취소
     *
     * @return array{list_ids: list<int>, saved_at: string|null}
     */
    public function update(Request $request, Store $store): array
    {
        /** @var User $user */
        $user = $request->user();

        $validated = $request->validate([
            'list_ids' => ['present', 'array'],
            'list_ids.*' => ['integer', 'distinct', Rule::exists('saved_lists', 'id')->where('user_id', $user->id)],
        ]);

        $listIds = array_map(intval(...), $validated['list_ids']);
        sort($listIds);

        $savedAt = $user->saveStore($store, $listIds);

        return [
            'list_ids' => $listIds,
            'saved_at' => $savedAt?->toIso8601String(),
        ];
    }
}
