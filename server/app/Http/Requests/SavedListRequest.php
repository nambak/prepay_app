<?php

namespace App\Http\Requests;

use App\Models\SavedList;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * 리스트 이름: 만들기와 이름 바꾸기가 같이 쓴다
 * 앞뒤 공백은 전역 TrimStrings가 제거하고, 같은 회원 안에서 같은 이름은 막는다
 */
class SavedListRequest extends FormRequest
{
    /**
     * 이름 바꾸기는 내 리스트만. 남의 리스트면 검증보다 먼저 404를 돌려줘서
     * 그 리스트가 있는지 드러내지 않는다
     */
    public function authorize(): bool
    {
        $list = $this->route('saved_list');
        abort_if($list instanceof SavedList && ! $list->user()->is($this->user()), 404);

        return true;
    }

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
                'max:'.SavedList::NAME_LENGTH,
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
