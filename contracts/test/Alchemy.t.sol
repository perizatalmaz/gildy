pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Alchemy} from "../src/Alchemy.sol";


contract AlchemyTest is Test {

    Alchemy alchemy;
    address alice = address(0xA11CE); // тестовый игрок Алиса
    address bob = address(0xB0B); // тестовый игрок Боб

    // Запускается перед каждым тестом 
    function setUp() public {
        alchemy = new Alchemy();
    }


    // Тут проверка успешной выдачи стартового зелья, проверяем что id зелья = 0, что общее количество зелий = 1, что владелец зелья - alice, что имя зелья = "Fire Brew", что сила зелья = 50, что родительские id = 0
    function testMintStarterSuccess() public {
        vm.prank(alice); //  вызов идёт от имени alice (то есть vm.prank присваивает в msg.sender значение alice!!!!!!!)

        uint256 id = alchemy.mintStarter("Fire Brew", 1, "Haste", 50, 180);

        assertEq(id, 0);
        assertEq(alchemy.totalPotions(), 1);
        assertEq(alchemy.potionToOwner(id), alice);

        Alchemy.Potion memory p = alchemy.getPotion(id);
        assertEq(p.tokenId, 0);
        assertEq(p.name, "Fire Brew");
        assertEq(p.colorId, 1);

        assertEq(p.effect, "Haste");
        assertEq(p.sideEffect, "");
        assertEq(p.rarity, "Common");

        assertEq(p.power, 50);
        assertEq(p.durationSec, 180);
        assertEq(p.price, alchemy.BASE_PRICE());

        assertEq(p.parentId1, alchemy.NO_PARENT());
        assertEq(p.parentId2, alchemy.NO_PARENT());
        assertEq(p.createdAt, block.timestamp);
    }



    // Проверка на пустое имя зелья 
    function testEmptyNameReverts() public {

        vm.prank(alice);
        vm.expectRevert("Empty name");
        alchemy.mintStarter("", 1, "Haste", 50, 180);
    }


    // Проверяем нижнюю границу, (оно должно быть от 20 до 90), если не входит то Power out of range
    function testPowerOutOfRangeReverts() public {

        vm.prank(alice);
        vm.expectRevert("Power out of range");
        alchemy.mintStarter("Weak Brew", 1, "Haste", 10, 180);
    }


    function testPowerTooHighReverts() public {

        vm.prank(alice);
        vm.expectRevert("Power out of range");
        alchemy.mintStarter("Over Brew", 1, "Haste", 91, 180);
    }

    function testDurationTooShortReverts() public {


        vm.prank(alice);
        vm.expectRevert("Duration out of range");
        alchemy.mintStarter("Short Brew", 1, "Haste", 50, 59);
    }



    function testDurationOutOfRangeReverts() public {

        vm.prank(alice);
        vm.expectRevert("Duration out of range");
        alchemy.mintStarter("Long Brew", 1, "Haste", 50, 601);
        
    }





    function testInitialGuildAndTableState() public view {



        assertEq(alchemy.totalQuests(), 0);
        assertEq(alchemy.currencyBalance(alice), 0);
        assertEq(alchemy.reputation(alice), 0);

        
        (uint256 comboColor, bool exists) = alchemy.getColorCombo(1, 2);
        assertEq(comboColor, 2);
        assertTrue(exists);

        // Пара, которой нет в таблице (цвета одинаковые, таких комбинай нет)
        (uint256 noCombo, bool noExists) = alchemy.getColorCombo(1, 1);
        assertEq(noCombo, 0);
        assertFalse(noExists);
    }



    // Затем по скрещиванию:


    function testBreedPotionsDominantAndStats() public {

        vm.startPrank(alice);
        uint256 id1 = alchemy.mintStarter("Fire Brew", 1, "Warmth", 80, 300);
        uint256 id2 = alchemy.mintStarter("Ice Elixir", 2, "Defense", 40, 180);


        // Доминант здесь id2 -  первое слово Ice,  второе слово второго родителя Brew, итого Ice Brew
        // Комбинация Warmth + Defense , получаем  Fire Resistance (+4 к силе и +25 к длительности )
        uint256 childId = alchemy.breedPotions(id1, id2, id2);
        vm.stopPrank();


        Alchemy.Potion memory child = alchemy.getPotion(childId);
        assertEq(child.parentId1, id1);
        assertEq(child.parentId2, id2);
        assertEq(child.name, "Ice Brew");
        assertEq(child.effect, "Fire Resistance");

        
        // rawPower = (40*60 + 80*40 + 50)/100 + 4 = 56 + 4 = 60
        assertEq(child.power, 60);


        // rawDuration = (180*60 + 300*40 + 50)/100 + 25 = 228 + 25 = 253
        assertEq(child.durationSec, 253);
        assertEq(alchemy.potionToOwner(childId), alice);

    }



    // И на реверты при неправльных родителях и доминанте
    function testBreedPotionsReverts() public {


        vm.startPrank(alice); // от имени Алисы - хозяина
        uint256 id1 = alchemy.mintStarter("Fire Brew", 1, "Warmth", 50, 180);
        uint256 id2 = alchemy.mintStarter("Ice Elixir", 2, "Defense", 50, 180);

        vm.expectRevert("Same parent");
        alchemy.breedPotions(id1, id1, id1);

        vm.expectRevert("Invalid dominant id");
        alchemy.breedPotions(id1, id2, 999);
        vm.stopPrank();


        // bob хозяином то не является
        vm.prank(bob);
        vm.expectRevert("It is Not owner");
        alchemy.breedPotions(id1, id2, id1);
    }
    

    // Получения
    // Нужен эффект Warmth, сила от 50, репутация 0, награда 150 и 25 репутации
    function makeQuest() internal returns (uint256) {

        return alchemy.createQuest("Warm task", "Warmth", 50, 0, 150, 25);
    }



    //выдаём игроку зелье с нужным эффектом и силой
    function makePotion(address player, string memory effect, uint256 power) internal returns (uint256) {

        vm.prank(player);
        return alchemy.mintStarter("Fire Brew", 1, effect, power, 180);


    }




    // у Алисы подходящее зелье, она его сдаёт и получает монеты и репутацию
    function testQuestRewardSuccess() public {


        uint256 questId = makeQuest();
        uint256 potionId = makePotion(alice, "Warmth", 60);
        vm.prank(alice);


        alchemy.completeQuest(questId, potionId);
        assertEq(alchemy.currencyBalance(alice), 150);
        assertEq(alchemy.reputation(alice), 25);



    }




    // создает это только гилдия
    function testNotGuildReverts() public {


        vm.prank(alice);
        vm.expectRevert("Not guild");
        makeQuest();


    }




    //чужое зелье сдать нельзя (зелье Алисы, а сдаёт Боб)
    function testQuestNotOwnerReverts() public {


        uint256 questId = makeQuest();
        uint256 potionId = makePotion(alice, "Warmth", 60);

        vm.prank(bob);
        vm.expectRevert("It is Not owner");
        alchemy.completeQuest(questId, potionId);


    }




    // Слабое зелье: нужно от 50, а у нас только 40
    function testQuestPowerTooLowReverts() public {


        uint256 questId = makeQuest();
        uint256 potionId = makePotion(alice, "Warmth", 40);
        vm.prank(alice);


        vm.expectRevert("Power too low");
        alchemy.completeQuest(questId, potionId);
    }




    // Эффект не тот
    function testQuestWrongEffectReverts() public {


        uint256 questId = makeQuest();
        uint256 potionId = makePotion(alice, "Speed", 60);
        vm.prank(alice);

        vm.expectRevert("Wrong effect");
        alchemy.completeQuest(questId, potionId);
    }



    //продажа и покупка
    // Тут Алиса выставляет зелье на продажу, а потом снимает. Смотрим, что объявление включилось и выключилось
    function testListingAndCancelSuccess() public {

        uint256 potionId = makePotion(alice, "Warmth", 60);
        vm.startPrank(alice);
        alchemy.createListing(potionId, 100);
        (address seller, uint256 price, bool active) = alchemy.listings(potionId);


        assertEq(seller, alice);
        assertEq(price, 100);
        assertTrue(active);


        alchemy.cancelListing(potionId);
        (, , active) = alchemy.listings(potionId); // берём только поле active, остальное не нужно
        assertFalse(active);
        vm.stopPrank();
    }




    //чужое зелье продать нельзя
    function testListingNotOwnerReverts() public {

        uint256 potionId = makePotion(alice, "Warmth", 60);
        vm.prank(bob);
        vm.expectRevert("It is Not owner");
        alchemy.createListing(potionId, 100);
    }


    //Покупка. Алиса продаёт за 100, а Боб покупает
    function testBuyPotionSuccess() public {

        uint256 potionId = makePotion(alice, "Speed", 60);
        vm.prank(alice);
        alchemy.createListing(potionId, 100);

        uint256 questId = makeQuest();
        uint256 bobPotion = makePotion(bob, "Warmth", 60);

        vm.startPrank(bob);
        alchemy.completeQuest(questId, bobPotion);
        alchemy.buyPotion(potionId);


        vm.stopPrank();
        assertEq(alchemy.potionToOwner(potionId), bob);
        assertEq(alchemy.currencyBalance(bob), 50);
        assertEq(alchemy.currencyBalance(alice), 100);
        (, , bool active) = alchemy.listings(potionId);
        assertFalse(active);
    }

    // без денег купить нельзя 
    function testBuyNoMoneyReverts() public {

        uint256 potionId = makePotion(alice, "Warmth", 60);
        vm.prank(alice);
        alchemy.createListing(potionId, 100);


        vm.prank(bob);
        vm.expectRevert("Not enough foreign currency");
        alchemy.buyPotion(potionId);

    }



    // свое зелье купить нельзя
    function testBuyOwnPotionReverts() public {

        uint256 potionId = makePotion(alice, "Warmth", 60);
        vm.startPrank(alice);
        alchemy.createListing(potionId, 100);


        vm.expectRevert("Cannot buy own potion");
        alchemy.buyPotion(potionId);
        vm.stopPrank();
    }
}
