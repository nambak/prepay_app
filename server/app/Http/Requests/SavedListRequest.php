<?php

namespace App\Http\Requests;

use App\Models\SavedList;
use App\Rules\MaxGraphemes;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * 리스트 이름: 만들기와 이름 바꾸기가 같이 쓴다
 * 앞뒤 공백은 전역 TrimStrings가 제거하고, 같은 회원 안에서 같은 이름은 막는다
 */
class SavedListRequest extends FormRequest
{
    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'name' => [
                'required',
                'string',
                new MaxGraphemes(SavedList::NAME_LENGTH),
                // 글자 하나에 붙는 기호는 끝없이 붙일 수 있어서, 칸 크기(255)도 넘지 않게 한다
                'max:255',
                Rule::unique('saved_lists')
                    ->where('user_id', $this->user()->id)
                    ->ignore($this->route('saved_list')),
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return ['name.unique' => '같은 이름의 리스트가 있어요.'];
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return ['name' => '리스트 이름'];
    }
}
