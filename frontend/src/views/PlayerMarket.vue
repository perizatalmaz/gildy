<template>
  <main class="market-page">
    <div class="page-header">
      <h1>Рынок игроков</h1>
      <p>Здесь игроки смогут покупать и продавать зелья</p>
      <p>Ваш баланс валюты в контракте: {{ balance }} · Репутация: {{ reputation }}</p>

      <!-- Обновление лотов и баланса из блокчейна -->
      <button type="button" @click="refreshMarket">
        Обновить рынок
      </button>
    </div>

    <div class="market-list">
      <div
        v-for="item in items"
        :key="item.tokenId"
        class="market-card"
      >
        <h3>#{{ item.tokenId }} — {{ item.name }}</h3>
        <p>Эффект: {{ item.effect }} · Сила: {{ item.power }}</p>
        <p>Владелец: {{ item.owner.slice(0, 6) }}...{{ item.owner.slice(-4) }}</p>

        <!-- Если лот активен: продавец может снять, остальные могут купить -->
        <template v-if="item.active">
          <p>Цена лота: {{ item.price }}</p>

          <button
            v-if="item.seller.toLowerCase() === currentAddress.toLowerCase()"
            type="button"
            @click="cancelItem(item.tokenId)"
          >
            Снять с продажи
          </button>

          <button
            v-else
            type="button"
            @click="buyItem(item.tokenId)"
          >
            Купить
          </button>
        </template>

        <!-- Если зелье не на продаже и принадлежит текущему кошельку -->
        <template v-else-if="item.owner.toLowerCase() === currentAddress.toLowerCase()">
          <input
            v-model.number="prices[item.tokenId]"
            type="number"
            min="1"
            placeholder="Цена"
          />
          <button type="button" @click="listItem(item.tokenId)">
            Выставить на продажу
          </button>
        </template>
      </div>
    </div>
  </main>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { connectWallet } from '../web3/contract'

// Адрес активного кошелька
const currentAddress = ref('')
// Валюта и репутация из контракта Alchemy
const balance = ref(0)
const reputation = ref(0)
// Список зелий и их лотов
const items = ref([])
// Цены для выставления на продажу по tokenId
const prices = ref({})

// Загрузка баланса, репутации и всех лотов из блокчейна
async function refreshMarket() {
  const { contract, address } = await connectWallet()
  currentAddress.value = address
  balance.value = Number(await contract.currencyBalance(address))
  reputation.value = Number(await contract.reputation(address))

  const total = Number(await contract.totalPotions())
  const list = []

  for (let id = 0; id < total; id++) {
    const [potion, owner, listing] = await Promise.all([
      contract.getPotion(id),
      contract.potionToOwner(id),
      contract.listings(id)
    ])

    list.push({
      tokenId: id,
      name: potion.name,
      effect: potion.effect,
      power: Number(potion.power),
      owner,
      seller: listing.seller,
      price: Number(listing.price),
      active: listing.active
    })
  }

  items.value = list
}

// Выставление своего зелья на продажу
async function listItem(potionId) {
  const price = Number(prices.value[potionId] || 100)
  const { contract } = await connectWallet()
  const tx = await contract.createListing(potionId, price)
  await tx.wait()
  await refreshMarket()
}

// Отмена активного лота
async function cancelItem(potionId) {
  const { contract } = await connectWallet()
  const tx = await contract.cancelListing(potionId)
  await tx.wait()
  await refreshMarket()
}

// Покупка выставленного зелья за валюту контракта
async function buyItem(potionId) {
  const { contract } = await connectWallet()
  const tx = await contract.buyPotion(potionId)
  await tx.wait()
  await refreshMarket()
}

onMounted(() => {
  refreshMarket()
})
</script>
