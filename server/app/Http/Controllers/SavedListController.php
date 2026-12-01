<?php

namespace App\Http\Controllers;

use App\Http\Requests\SavedListRequest;
use App\Http\Resources\SavedListResource;
use App\Models\SavedList;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\Response;
use Illuminate\Validation\ValidationException;

class SavedListController extends Controller
{
    /**
     * 리스트 만들기. 기본 리스트를 먼저 만들어 두고 개수를 센다
     */
    public function store(SavedListRequest $request, #[CurrentUser] User $user): SavedListResource
    {
        $user->defaultSavedList();
        if ($user->savedLists()->count() >= SavedList::LIST_COUNT) {
            throw ValidationException::withMessages([
                'name' => '리스트는 '.SavedList::LIST_COUNT.'개까지 만들 수 있어요.',
            ]);
        }

        $list = $user->savedLists()->create($request->validated());

        return new SavedListResource($list->loadCount('stores'));
    }

    /**
     * 리스트 이름 바꾸기. 기본 리스트도 이름은 바꿀 수 있다
     */
    public function update(SavedListRequest $request, SavedList $savedList): SavedListResource
    {
        $savedList->update($request->validated());

        return new SavedListResource($savedList->loadCount('stores'));
    }

    /**
     * 리스트 지우기. 기본 리스트는 지울 수 없다
     */
    public function destroy(SavedList $savedList, #[CurrentUser] User $user): Response
    {
        abort_unless($savedList->user()->is($user), 404);

        if ($savedList->is_default) {
            throw ValidationException::withMessages(['list' => '기본 리스트는 지울 수 없어요.']);
        }

        $user->deleteSavedList($savedList);

        return response()->noContent();
    }
}
