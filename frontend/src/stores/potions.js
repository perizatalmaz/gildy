import { ref } from 'vue'
import { connectWallet } from '../web3/contract'


//  список зелий для компонентов 
// Изначально понятно пустой массив
export const potions = ref([])


export const isLoadingPotions = ref(false)  // на всякий флаг загрузки - дабы показать что идет загрузка 



// Преобразуем ответа Solidity (кортеж/объект с BigInt) 
function mapContractPotion(rawPotion, owner, listing) {


  return {


    tokenId: Number(rawPotion.tokenId),

    name: rawPotion.name,

    colorId: Number(rawPotion.colorId),

    effect: rawPotion.effect,

    sideEffect: rawPotion.sideEffect,

    rarity: rawPotion.rarity,

    power: Number(rawPotion.power),

    durationSec: Number(rawPotion.durationSec),

    price: Number(rawPotion.price),

    parentId1: Number(rawPotion.parentId1),

    parentId2: Number(rawPotion.parentId2),

    createdAt: Number(rawPotion.createdAt),
    owner,


    // Дополнительно подтягиваем статус лота, чтобы в интерфейсе сразу было видно, выставлено ли зелье на продажу
    isListed: Boolean(listing?.active),

    listingPrice: listing?.active ? Number(listing.price) : null

    
  }
}



// Загружаем все зелья из Alchemy
// Если передать ownerAddress, можно отфильтровать только зелья конкретного игрока 

export async function loadPotionsFromChain(ownerAddress = '') {
  isLoadingPotions.value = true

  try {

    
    const { contract } = await connectWallet() // экземпляр контракта через подключённый кошелёк через contract.js


    // сколько всего зелий создано в контракте за всё время
    const total = Number(await contract.totalPotions())
    const loaded = []


    // циклом по id всех зелий идем, экземпляр получаем, владельца и если есть объявление о продаже
    for (let id = 0; id < total; id++) {
      const [rawPotion, owner, listing] = await Promise.all([
        contract.getPotion(id),
        contract.potionToOwner(id),
        contract.listings(id)
      ])


      const mapped = mapContractPotion(rawPotion, owner, listing)



      // мало ли если нет владельца и они не совпадают, то не добавляем 
      if (ownerAddress && mapped.owner.toLowerCase() !== ownerAddress.toLowerCase()) {
        continue
      }

      loaded.push(mapped)
    }



    
    potions.value = loaded.reverse()
    return potions.value
  } catch (error) {
    console.error('Ошибка загрузки зелий из блокчейна:', error)
    return potions.value
  } finally {
    isLoadingPotions.value = false
  }
}



// Создаём стартовое зелье в блокчейне - вызываем mintSterter из Alchemy
// Параметры должны проходить проверки контракта: непустое name, сила в [20..90], длительность в [60..600].
export async function mintStarterOnChain({ name, colorId, effect, power, durationSec }) {
  const { contract, address } = await connectWallet()

  // Отправляем транзакцию - по идее должно открыться окно MetaMask
  const tx = await contract.mintStarter(name, colorId, effect, power, durationSec)


  // Ждём включения anvilом транзакции
  await tx.wait()

  // Перечитываем список из контракта, чтобы экран сразу обновился
  await loadPotionsFromChain()

  return address

}



// Скрещиваем два зелья в блокчейне - это breedPotions
// Оба родителя должны принадлежать текущему кошельку и не стоять на продаже
export async function breedPotionsOnChain({ parentId1, parentId2, dominantId }) {
  const { contract } = await connectWallet()

  const tx = await contract.breedPotions(parentId1, parentId2, dominantId)
  await tx.wait()

  await loadPotionsFromChain()
}



// на всякий если сбросить все зелья
export function resetPotions() {
  potions.value = []
}
