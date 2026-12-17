<?php

namespace App\Http\Controllers;

use App\Http\Resources\StoreCategoryResource;
use App\Models\StoreCategory;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class StoreCategoryController extends Controller
{
    /**
     * 업종 목록: 이름의 가나다 순. 앱은 이 순서대로 보여준다
     *
     * @return array{categories: AnonymousResourceCollection}
     */
    public function __invoke(): array
    {
        return ['categories' => StoreCategoryResource::collection(StoreCategory::orderBy('name')->get())];
    }
}
