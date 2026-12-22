<?php

namespace App\Http\Requests;

use App\Enums\GroupColor;
use App\Enums\GroupRelation;
use App\Models\Group;
use App\Rules\MaxGraphemes;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * 그룹 만들기와 초대가 같이 쓴다. 경로에 그룹이 있으면 초대라서 초대 대상만 본다
 * 초대 대상이 하나라도 잘못되면 전체를 받지 않는다
 */
class GroupRequest extends FormRequest
{
    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        /** @var Group|null $group */
        $group = $this->route('group');

        $invitees = [
            'invitee_ids' => $group === null ? ['array'] : ['required', 'array'],
            'invitee_ids.*' => [
                'bail',
                'integer',
                'distinct',
                Rule::notIn([$this->user()->id]),
                // 탈퇴한 회원은 초대할 수 없다
                Rule::exists('users', 'id')->whereNull('withdrawn_at'),
                // 이미 그룹원이거나 초대 중인 회원은 다시 초대할 수 없다
                Rule::unique('group_members', 'user_id')->where('group_id', $group?->id),
            ],
        ];

        if ($group !== null) {
            return $invitees;
        }

        return [
            'name' => ['required', 'string', new MaxGraphemes(Group::NAME_LENGTH), 'max:255'],
            'color' => ['required', Rule::enum(GroupColor::class)],
            'relation' => ['required', Rule::enum(GroupRelation::class)],
            'relation_label' => [
                Rule::requiredIf($this->input('relation') === GroupRelation::Custom->value),
                'nullable',
                'string',
                new MaxGraphemes(Group::RELATION_LABEL_LENGTH),
                'max:255',
            ],
            ...$invitees,
        ];
    }

    /**
     * 그룹에 저장할 값. 관계를 직접 입력하지 않았으면 관계 이름은 저장하지 않는다
     *
     * @return array{name: string, color: string, relation: string, relation_label: string|null}
     */
    public function groupAttributes(): array
    {
        $groupRelation = $this->validated('relation') === GroupRelation::Custom->value
            ? $this->validated('relation_label')
            : null;

        return [
            ...$this->safe(['name', 'color', 'relation']),
            'relation_label' => $groupRelation,
        ];
    }

    /**
     * @return list<int>
     */
    public function inviteeIds(): array
    {
        return array_values(
            array_map(intval(...), $this->validated('invitee_ids', []))
        );
    }

    /**
     * @return array<string, string>
     */
    public function attributes(): array
    {
        return ['name' => '그룹 이름', 'relation_label' => '관계 이름'];
    }
}
