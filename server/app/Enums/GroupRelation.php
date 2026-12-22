<?php

namespace App\Enums;

/**
 * 그룹원과의 관계. 앱의 GroupRelation과 같은 값이고, 화면에 보이는 이름은 앱이 가진다
 * Custom은 직접 입력이라 groups.relation_label에 이름이 따로 있다
 */
enum GroupRelation: string
{
    case Family = 'family';
    case Couple = 'couple';
    case Friend = 'friend';
    case Team = 'team';
    case School = 'school';
    case Club = 'club';
    case Social = 'social';
    case Custom = 'custom';
}
