<?php

namespace App\Http\Controllers;

use App\Enums\PointType;
use App\Http\Resources\ChargeResource;
use App\Http\Resources\PointUseResource;
use App\Http\Resources\ServicePointResource;
use App\Models\User;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;

/**
 * 포인트 내역: 기간(year, month)내의 기록을 최신 순으로 돌려준다
 * 가게 찾기와 정렬은 앱이 받아 온 목록 안에서 한다
 */
class PointHistoryController extends Controller
{
    /**
     * 결제 내역: 충전 1건이 묶음 1개
     *
     * @return array{balance: int, items: AnonymousResourceCollection}
     */
    public function charges(Request $request): array
    {
        /** @var User $user */
        $user = $request->user();

        $lots = $this->latestIn($user->pointLots()->where('type', PointType::Charge), $request);

        return [
            'balance' => $this->balanceOf($user, PointType::Charge),
            'items' => ChargeResource::collection($lots),
        ];
    }

    /**
     * 가게 이용 내역: 차감 1건이 한 줄이다
     *
     * @return array{balance: int, items: AnonymousResourceCollection}
     */
    public function uses(Request $request): array
    {
        /** @var User $user */
        $user = $request->user();

        $uses = $this->latestIn($user->pointUses()->withAmountsByType()->withVisitNumber(), $request);

        return [
            'balance' => $this->balanceOf($user, PointType::Charge),
            'items' => PointUseResource::collection($uses),
        ];
    }

    /**
     * 서비스포인트: 받은 서비스포인트 1건이 묶음 1개
     *
     * @return array{balance: int, items: AnonymousResourceCollection}
     */
    public function service(Request $request): array
    {
        /** @var User $user */
        $user = $request->user();

        $lots = $this->latestIn($user->pointLots()->where('type', PointType::Service), $request);

        return [
            'balance' => $this->balanceOf($user, PointType::Service),
            'items' => ServicePointResource::collection($lots),
        ];
    }

    /**
     * 고른 기간의 기록을 가게와 함께 최신 순으로 불러온다
     *
     * @template TModel of Model
     *
     * @param  HasMany<TModel, User>  $query
     * @return Collection<int, TModel>
     */
    private function latestIn(HasMany $query, Request $request): Collection
    {
        return $query->whereBetween('created_at', $this->period($request))
            ->with('store')
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->get();
    }

    /**
     * 기간의 처음과 끝. month가 없으면 그 해 전체. 시각은 서버 시간대(Asia/Seoul) 기준이다
     *
     * @return array{0: Carbon, 1:Carbon}
     */
    private function period(Request $request): array
    {
        $validated = $request->validate([
            'year' => ['required', 'integer', 'digits:4'],
            'month' => ['filled', 'integer', 'between:1,12'],
        ]);

        $month = isset($validated['month']) ? (int) $validated['month'] : null;
        $from = Carbon::create((int) $validated['year'], $month ?? 1);

        return [$from, $month === null ? $from->copy()->endOfYear() : $from->copy()->endOfMonth()];
    }

    // 그 종류의 쓸 수 있는 포인트. 지갑(/api/wallet)의 charge·service와 같은 값이다
    private function balanceOf(User $user, PointType $type): int
    {
        return (int) $user->pointLots()
            ->where('type', $type)
            ->usable()
            ->sum('balance');
    }
}
