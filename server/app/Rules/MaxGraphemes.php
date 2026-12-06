<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Translation\PotentiallyTranslatedString;

/**
 * 글자 수 상한을 보이는 글자로 센다. 앱의 글자 수 표시와 같은 기준이다
 * Laravel의 max는 코드포인트로 세서 이모지를 2자로 본다
 */
class MaxGraphemes implements ValidationRule
{
    public function __construct(private int $max) {}

    /**
     * Run the validation rule.
     *
     * @param  Closure(string, ?string=): PotentiallyTranslatedString  $fail
     */
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (is_string($value) && grapheme_strlen($value) > $this->max) {
            $fail('validation.max.string')->translate(['max' => $this->max]);
        }
    }
}
