<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 저장 리스트: 회원이 가게를 나눠 담는 리스트. 회원마다 기본 리스트가 하나 있다
        Schema::create('saved_lists', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->index()->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->boolean('is_default')->default(false);
            $table->timestamps();
        });

        // 기본 리스트는 회원마다 하나. 요청이 겹쳐도 기본 리스트가 두 개 생기지 않게 DB가 막는다
        DB::statement(
            'CREATE UNIQUE INDEX saved_lists_user_default_unique 
                    ON saved_lists (user_id) 
                    WHERE is_default'
        );

        // 리스트에 담은 가게. created_at은 담은 시각이고, 내 리스트들에서 가장 이른 시각이 그 가게를 저장한 시각이다
        Schema::create('saved_list_store', function (Blueprint $table) {
            $table->foreignId('saved_list_id')->constrained()->cascadeOnDelete();
            $table->foreignId('store_id')->constrained()->cascadeOnDelete();
            $table->timestamp('created_at');

            $table->primary(['saved_list_id', 'store_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('saved_list_store');
        Schema::dropIfExists('saved_lists');
    }
};
