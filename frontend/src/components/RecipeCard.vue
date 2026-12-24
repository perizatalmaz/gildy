<template>
  <article class="recipe-card" :class="{ 'recipe-closed': !unlocked }">
    <template v-if="unlocked">
      <span class="recipe-id">#{{ recipe.id }}</span>
      <h3 class="recipe-name">{{ recipe.name }}</h3>
      <p class="recipe-type">
        {{ recipe.type === 'effect' ? 'Эффект' : 'Побочный эффект' }}
      </p>
      <div class="recipe-ingredients">
        <p>{{ recipe.a }}</p>
        <p>{{ recipe.b }}</p>
      </div>
    </template>

    <template v-else>
      <span class="recipe-id">#{{ recipe.id }}</span>
      <p class="recipe-unknown">Неизвестный рецепт</p>
    </template>
  </article>
</template>

<script setup>
import '../assets/RecipeCard.css'

defineProps({
  recipe: {
    type: Object,
    required: true
  },
  unlocked: {
    type: Boolean,
    required: true
  }
})
</script>