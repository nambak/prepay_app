<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * 회원 찾기: 전화번호 전체(숫자 10~11자리)나 뒤 4자리. 뒤 4자리로 찾을 때는 이름도 받는다
 */
class UserSearchRequest extends FormRequest
{
    /**
     * 뒤 4자리로 찾는지
     */
    public function lastFour(): bool
    {
        return is_string($this->input('phone')) && strlen($this->input('phone')) === 4;
    }

    /**
     * 번호 사이의 공백과 하이픈은 지우고 검사한다
     */
    protected function prepareForValidation(): void
    {
        if (is_string($this->input('phone'))) {
            $this->merge(['phone' => preg_replace('/[\s-]/', '', $this->input('phone'))]);
        }
    }

    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'phone' => ['required', 'string', 'regex:/^([0-9]{4}|[0-9]{10,11})$/'],
            'name' => [Rule::requiredIf($this->lastFour()), 'nullable', 'string'],
            // 내가 그룹장인 그룹만. 그 그룹의 그룹원이거나 초대 중인 회원에 초대할 수 없다고 표시한다
            'group_id' => [
                'nullable',
                'integer',
                Rule::exists('groups', 'id')->where('owner_id', $this->user()->id),
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'phone.regex' => '전화번호 전체나 뒤 4자리를 숫자로 입력해 주세요.',
            'name.required' => '뒤 4자리로 찾을 때는 이름도 입력해 주세요.',
        ];
    }
}
