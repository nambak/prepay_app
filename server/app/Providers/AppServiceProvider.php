<?php

namespace App\Providers;

use Carbon\CarbonImmutable;
use Filament\Support\Facades\FilamentTimezone;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Date;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Str;
use Illuminate\Validation\Rules\Password;
use Laravel\Sanctum\PersonalAccessToken;
use Laravel\Sanctum\Sanctum;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        $this->configureDefaults();

        // API Resource를 data로 감싸지 않는다. 다른 API처럼 응답 맨 위에 바로 값이 온다.
        JsonResource::withoutWrapping();

        // 가게·리스트 경로의 id는 18자리까지의 숫자만 받는다. PostgreSQL은 'abc'나 bigint(19자리)를 넘는 수를
        // id와 비교하면 쿼리 오류(500)를 내서, 경로에서 404로 끝낸다.
        Route::patterns([
            'store' => '[0-9]{1,18}',
            'saved_list' => '[0-9]{1,18}',
        ]);

        // DB에는 UTC로 저장하고, 관리자 웹에서는 한국 시간으로 보여준다.
        FilamentTimezone::set('Asia/Seoul');

        // 로그인 시도 제한: 같은 이메일 + IP로 1분에 5번. 통신사 망은 여러 휴대폰이 IP 하나를 함께 써서 IP만 보지 않는다.
        // 같은 IP에서 이메일을 바꿔 가며 시도하는 것은 IP 전체 1분에 30번으로 한다.
        RateLimiter::for('login', function (Request $request) {
            $email = $request->input('email');

            return [
                Limit::perMinute(5)
                    ->by((is_string($email) ? Str::lower($email) : '').'|'.$request->ip()),
                Limit::perMinute(30)
                    ->by($request->ip()),
            ];
        });

        // 탈퇴한 회원의 토큰은 받지 않는다. 탈퇴와 로그인이 동시에 들어와 탈퇴 뒤에 토큰이 생겨도 쓸 수 없다.
        Sanctum::authenticateAccessTokensUsing(
            fn (PersonalAccessToken $token, bool $isValid): bool => $isValid && $token->tokenable->withdrawn_at === null
        );

        // 토큰 앞의 id도 경로 id처럼 18자리까지의 숫자만 받는다. bigint를 넘으면 PostgreSQL이 쿼리 오류(500)를 낸다
        Sanctum::getAccessTokenFromRequestUsing(function (Request $request): ?string {
            $token = $request->bearerToken();

            return preg_match('/^\d{1,18}\|./', $token ?? '') === 1 ? $token : null;
        });
    }

    /**
     * Configure default behaviors for production-ready applications.
     */
    protected function configureDefaults(): void
    {
        Date::use(CarbonImmutable::class);

        DB::prohibitDestructiveCommands(
            app()->isProduction(),
        );

        Password::defaults(fn (): ?Password => app()->isProduction()
            ? Password::min(12)
                ->mixedCase()
                ->letters()
                ->numbers()
                ->symbols()
                ->uncompromised()
            : null,
        );
    }
}
