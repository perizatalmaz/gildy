<template>
  <div class="shop-background">
    <main class="shop-page">

      <!-- Вызов уведомления -->
      <div v-if="purchaseMessage" class="purchase-notification">
        {{ purchaseMessage }}
      </div>

      <div class="page-header">
        <h1>Магазин зелий</h1>
        <p>Приобретайте базовые зелья для своей коллекции.</p>

        <!-- Быстрый минт стартового зелья в контракт Alchemy -->
        <button type="button" @click="mintStarter">
          Создать стартовое зелье в блокчейне
        </button>
      </div>

      <!-- Шаблон карточки -->
      <!-- Для каждого товара передается объект и подписывается событие -->
      <div class="shop-potion-list">
        <div
          v-for="potion in potions"
          :key="potion.tokenId"
          class="potion-item"
        >
          <ShopPotionCard
            :potion="potion"
            @purchased="showPurchaseMessage"
          />
        </div>

        <!-- Шаблон полки -->
        <!-- 2 ряда, row принимает 1 и 2 -->
        <!-- Полка ставится на четные строки - под товарами, растягивается -->
        <div
          v-for="row in Math.ceil(potions.length / 5)"
          :key="'shelf-' + row"
          class="shelf-image"
          :style="{ gridRow: row * 2, gridColumn: '1 / -1' }"
        ></div>
      </div>
    </main>
  </div>
</template>

<script setup>
import { potions } from '../data/potions'
import { mintStarterOnChain } from '../stores/potions'
import ShopPotionCard from '../components/ShopPotionCard.vue'
import { ref, onUnmounted } from 'vue'
import '../assets/Shop.css'

// Реактивная строка для текста уведомления
const purchaseMessage = ref('')
let notificationTimer = null

// Показ уведомления о покупке
function showPurchaseMessage(text = 'Покупка прошла') {
  purchaseMessage.value = text
  // Отмена предыдущего таймера
  clearTimeout(notificationTimer)
  // Таймер на 2 сек
  notificationTimer = setTimeout(() => {
    purchaseMessage.value = ''
  }, 2000)
}

// Минт стартового зелья в смарт-контракт
async function mintStarter() {
  await mintStarterOnChain({
    name: 'Starter Elixir',
    colorId: 1,
    effect: 'Warmth',
    power: 50,
    durationSec: 120
  })
  showPurchaseMessage('Зелье создано в блокчейне')
}

// Хук жизненного цикла для отмены таймера
onUnmounted(() => {
  clearTimeout(notificationTimer)
})
</script>
