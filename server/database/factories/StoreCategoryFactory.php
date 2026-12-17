<?php

namespace Database\Factories;

use App\Enums\StoreKind;
use App\Enums\StoreSection;
use App\Models\StoreCategory;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<StoreCategory>
 */
class StoreCategoryFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => fake()->unique()->word(),
            'kind' => fake()->randomElement(StoreKind::cases()),
            'section' => fake()->randomElement(StoreSection::cases()),
        ];
    }
}
