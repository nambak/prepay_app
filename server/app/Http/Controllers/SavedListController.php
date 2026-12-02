<?php

namespace App\Http\Controllers;

use App\Http\Requests\SavedListRequest;
use App\Http\Resources\SavedListResource;
use App\Models\SavedList;
use App\Models\User;
use Illuminate\Container\Attributes\CurrentUser;
use Illuminate\Http\Response;
use Illuminate\Routing\Attributes\Controllers\Authorize;

class SavedListController extends Controller
{
    /**
     * 리스트 만들기. 개수 상한을 넘으면 422
     */
    public function store(SavedListRequest $request, #[CurrentUser] User $user): SavedListResource
    {
        $list = $user->createSavedList($request->validated('name'));

        return new SavedListResource($list->loadCount('stores'));
    }

    /**
     * 리스트 이름 바꾸기. 기본 리스트도 이름은 바꿀 수 있다
     */
    #[Authorize('update', 'saved_list')]
    public function update(SavedListRequest $request, SavedList $savedList): SavedListResource
    {
        $savedList->update($request->validated());

        return new SavedListResource($savedList->loadCount('stores'));
    }

    /**
     * 리스트 지우기. 기본 리스트는 지울 수 없다
     */
    #[Authorize('delete', 'saved_list')]
    public function destroy(SavedList $savedList, #[CurrentUser] User $user): Response
    {
        $user->deleteSavedList($savedList);

        return response()->noContent();
    }
}
