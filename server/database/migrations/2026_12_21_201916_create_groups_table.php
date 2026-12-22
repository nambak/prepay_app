<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 그룹: 포인트를 함께 쓰는 사람들. 만든 회원이 그룹장이다
        Schema::create('groups', function (Blueprint $table) {
            $table->id();
            $table->foreignId('owner_id')->index()->constrained('users')->cascadeOnDelete();
            $table->string('name');
            $table->string('color');
            $table->string('relation');
            // 관계를 직접 입력했을 때만 채운다
            $table->string('relation_label')->nullable();
            $table->timestamps();
        });

        // 그룹원과 초대. joined_at이 비어 있으면 초대 중이고, 수락하면 채운다. 거절하면 줄을 지운다
        // 그룹장도 한 줄 있다. created_at은 초대한 시각이다
        Schema::create('group_members', function (Blueprint $table) {
            $table->foreignId('group_id')->constrained('groups')->cascadeOnDelete();
            $table->foreignId('user_id')->index()->constrained()->cascadeOnDelete();
            $table->timestamp('joined_at')->nullable();
            $table->timestamps();

            $table->primary(['group_id', 'user_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('group_members');
        Schema::dropIfExists('groups');
    }
};
