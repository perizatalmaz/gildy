<template>
  <main class="collection-page">
    <div class="page-header">

      <!-- Кнопка для ручного обновления списка зелий -->

      <button class="reset-button" @click="reloadPotions">
        Обновить из блокчейна
      </button>

      <!--  выдача одного стартового зелья (вызов MetaMask) -->
      <button class="reset-button" @click="createStarterPotion">
        Создать стартовое зелье
      </button>

      <h1>Моя коллекция</h1>
      <p>Здесь собраны все ваши алхимические зелья.</p>

      <div class="task-summary">
        <h2>Задание:</h2>
        <router-link v-if="activeTask" to="/alchemy" class="active-task-link">
          Есть активное задание
        </router-link>
        <p v-else>Активных заданий нет</p>
      </div>
    </div>

    <div class="collection-info">

      <!-- Показываем статус загрузки, пока идёт запрос к anvil -->

      <span v-if="isLoadingPotions">Загрузка зелий из блокчейна...</span>
      <span v-else>Всего зелий: {{ potions.length }}</span>
    </div>

    <!-- Список карточек зелий из контракта -->
    <div class="collection-potion-list">
      <div v-for="potion in potions" :key="potion.tokenId" class="potion-item">
        <PotionCard :potion="potion" />
      </div>


      <!-- Полки под карточками (оставлены как в исходном макете) -->
      <div
        v-for="row in Math.ceil(potions.length / 3)"
        :key="'shelf-' + row"
        class="shelf-image"
        :style="{ gridRow: row * 2, gridColumn: '1 / -1' }"
      ></div>
    </div>
  </main>
</template>

<script setup>
import { onMounted } from 'vue'
import { connectWallet } from '../web3/contract'
import {
  potions,
  isLoadingPotions,
  loadPotionsFromChain,
  mintStarterOnChain
} from '../stores/potions'
import { activeTask } from '../stores/tasks'
import PotionCard from '../components/PotionCard.vue'
import '../assets/Profile.css'



// список зелий текущего кошелька(адресса) из блокчейна
async function reloadPotions() {
  const { address } = await connectWallet()
  await loadPotionsFromChain(address)
}


// создание стартового зелья
const starterPresets = [
  { name: 'Starter Elixir', colorId: 1, effect: 'Warmth', power: 50, durationSec: 120 },
  { name: 'Frost Drop', colorId: 2, effect: 'Frost', power: 70, durationSec: 180 },
  { name: 'Forest Dew', colorId: 3, effect: 'Healing', power: 35, durationSec: 240 }
]

async function createStarterPotion() {
  const preset = starterPresets[potions.value.length % starterPresets.length]
  await mintStarterOnChain(preset)
  await reloadPotions()
}



// Автоматически читаем зелья при открытии страницы Моя коллекция
onMounted(() => {
  reloadPotions()
})
</script>
