pragma solidity ^0.8.20;

contract Alchemy {

    // Здесь вот была проблемма, сначала я сделал родительские id = 0, но это не совсем правильно, потому что если у нас будет зелье с id = 0, то оно будет считаться родителем а это не так. Поэтому я сделал константу NO_PARENT = type(uint256).max, которая будет означать что у зелья нет родителей. И в тестах я тоже поменял проверку с 0 на  на NO_PARENT.
    // по сути NO_PARENT - это 2 ^ 256 - 1, не думаю что у нас разрастёться до стольки зелий
    // Если родитель не существует для зкелья , то его id = NO_PARENT, тогда для такого зелья: parentId1 = NO_PARENT и parentId2 = NO_PARENT
    uint256 public constant NO_PARENT = type(uint256).max;
    
    address public guild;  // Адрес гильдии, от ИМЕНИ ЕЕ ГЛАВНОЕ ВЗАИМОДЕЙСТВИЕ


    // КОНСТРУКТОР, НО ОН НЕ КАК В ДРУГИХ ЯЗЫКАХ КОНСТРУКТОРЫ В ООП, ОН ВЫЗЫВАЕТСЯ ОДИН РАЗ ВСЕГО ДЛЯ КОНТРАКТА - ПРИ  ЕГО ДЕПЛОИ В БЛОКЧЕЙН
    constructor() {

        guild = msg.sender;   // по умолчанию все делаем от имени ГИЛЬДИИ GUILD, если надо рядовых пользователей для тестов - можно через метод  vm.prank() 

        initSideEffectCoeffs();   // сразу заполняем коэфициенты негативного влияния побочных эффектов на цену зелий
        initColorCombos();       // заполняем таблицу для комбинаций цветов(для скрешивани)
        initEffectAndSideCombos();  // а это различные комбинации двух эффектов , а также комбинации двух побочных эффектов - дают другие эффекты и побочыне эффекты

    }





    // ВАЖНЫЙ МОММЕНТ: ВСЕ СИМВОЛЫ ПИШИ СЕРЁГА ЛАТИНИЦЕЙ!!! ТЕ ЖЕ СТРОКИ - ИНАЧЕ ПРОБЛЕММЫ С КОДИРОВКОЙ


    struct Potion {

        uint256 tokenId; // так и не понял, в чем разница с id, но в документации рекомедовалось использовать (назначается контрактом)

        string name; //  При скрещивании потомок наследует первое слово от доминанта, второе слово  от второго родителя

        uint256 colorId; // цвет по ID (определяется при скрещивании по таблице)


        // основной эффект зелья, он определяется по таблице, если записи в таблице нет, то по эффект наследуются от доминирующего родителя
        string effect;


        string sideEffect; // побочный эффект (может быть пустым )


        string rarity; // По редкости по возрастанию: Commonm, Rare, Epic, Legendary

        uint256 power; // сила основного эффекта - от 20 до 90 , там по формуле считается

        uint256 durationSec; // от 60 до 600 секунд, время действия зелья

        uint256 price;    // итоговая цена в игровой валюте

        uint256 parentId1;  // ссылка на первого родителя(id)

        uint256 parentId2 ;  // ссылка на второго родителя(id)

        uint256 createdAt; // даьа создания зелья

    }





    // Эти структуры для хранения комбинаций эффектов и побочных эффектов, которые могут возникнуть при скрещивании зелий. Нужны для определения какой эффект или побочный эффект будет у потомка в зависимости от эффектов родителей. 
    // Также они могут содержать бонусы к силе и длительности эффекта.

    struct EffectCombo {   // если комбинации нет, то потомок получает эффект доминанта, бонусов нет соответсвенно
        bool exists; 
        string resultEffect;   //  какой основной эффект получится у потомка(если есть комбинация в таблице)
        int256 powerBonus;     // бонус к силе, он может быть отрицательным)
        int256 durationBonusSec;  // бонус к длительности эффекта, он может быть отрицательным)
    }



    // Побочный эффект - У НАС ВСЕ ПОБОЧНЫЕ ЭФФЕКТЫ НЕГАТИВНЫЕ(ОТРИЦАТЕЛЬНО ВЛИЯЮТ НА ЗЕЛЬЕ!!!)

    struct SideEffectCombo { // если нет комбинации, то потомок получает побочный эффект от доминанта
        bool exists;
        string resultSideEffect; // какой побочный эффект получится у потомка(если есть комбинация в таблице)
    }



    // ВОТ ЭТО ВАЖНО!!! ЭТО ЗАДАНИЕ(ПОРУЧЕНИЕ) ОТ ГИЛЬДИИ. ПОРУЧЕНИЯ БЫВАЮТ РАЗЛИЧНОЙ СЛОЖНОСТИ
    // ПОЛЬЗОВАТЕЛЬ ВЫПОЛНЯЕТ ЗАДАНИЕ, ИСПОЛЬЗУЯ ЗЕЛЬЕ(но надо проверить подходящее ли зелье по эффекту и силе)
    // ЗА ВЫПОЛНЕНИЕ ЗАДАНИЯ ПОЛЬЗОВАТЕЛЬ ПОЛУЧАЕТ НАГРАДУ В ВИДЕ ИГРОВОЙ ВАЛЮТЫ И РЕПУТАЦИИ. ЭТО ОТКРЫВАЕТ ДОСТУП К БОЛЕЕ СЛОНЫМ ЗАДАНИЯМ
    struct Quest {
        string title;
        string requiredEffect;   // какой эффект должен быть у зелья, чтобы выполнить поручение
        uint256 minPower;   // минимальная сила зелья чтобы было возможно выполненеи поручения
        uint256 minReputation;  // минимальная репутация игрока, чтобы было возможно выполненеи поручения
        uint256 rewardCurrency;  // награда в валюте
        uint256 rewardReputation;  // сколько репутации даётся
        bool active;       // активно ли задание или нет
    }



    // объявление о продаже зелья на рынке
    // по концепции игрок может продавать зелья другим участникам через децентрализованный рынок
    struct Listing {
        address seller;  
        uint256 price;
        bool active;
    }


    // ЕСЛИ ЧТО Я КОНСТАНТЫ СДЕЛАЛ, А ТО ПУТАЛСЯ ПОСТОЯННО
    uint256 public constant BASE_PRICE = 100;

    uint256 public constant MIN_POWER = 20;

    uint256 public constant MAX_POWER = 90;

    uint256 public constant MIN_DURATION_SEC = 60;

    uint256 public constant MAX_DURATION_SEC = 600;

    // т.к в Solisity нету чисел с плавающей точкой, а у нас в концепции есть добные коэфициенты(например 0.9 для побочного эффекта или 1 + quality/100 для качества)
    // то будем умножать просто на 100 будем умножать, то есть коэфициенту будут от 0 до 100
    uint256 public constant COEFF_SCALE = 100;




    Potion[] private potions;

    mapping(uint256 => address) public potionToOwner; // по id зелья адрес владельца его

    mapping(address => uint256) public currencyBalance;  // баланс для каждого игрока 
    mapping(address => uint256) public reputation; 
    mapping(uint256 => Listing) public listings; //    активные лоты на рынке по id зелья

    Quest[] public quests; //  задания гильдий




    // По colorCombos была проблема: например у красного цвета id = 4, у синего id = 5, 
    // тогда по сути mapping[4][5] = mapping[5][4], но это дублирование данных, тем более, если придется
    // изменить mapping[4][5], то придется менять и mapping[5][4], что плохо.
    //  Поэтому я сделал так, что если colorA <= colorB, то mapping[colorA][colorB], иначе mapping[colorB][colorA].
    //  То всегда будет только одна комбинацияцветов, без всякой симметрии - ФУНКЦИЯ getColorCombo()

    mapping(uint256 => mapping(uint256 => uint256)) private colorCombos; // по двум цветам родителей(по их id) определяется рзультирущйи цвет(id)
    mapping(uint256 => mapping(uint256 => bool)) private hasColorCombo;  // тут на всякий по компбинациям (если в таблице комбинация или нет)


    // ТУТ ВАЖНЫЙ ТОЖЕ МОМЕНТ, НАСКОЛЬКО Я ПОНЯЛ, СТРОКУ ПОЛОЖИТЬ В MAP ОЧЕНЬ ЗАТРАТНО - НАДО ХЕШИРОВАТЬ, СРАВНИВАТЬ И ТД
    // ПОЭТОМУ ВРОДЕ ЛУЧШЕ ИСПОЛЬЗОВАТЬ  byte32 - 32 байта, а хеш строки в Solidity как раз длиной в 32 байта
    // Поэтому мы берем комбинацию двух строк - соответсвенно эффектов первого и второго родителя
    // Объединяем их в одну строку и хешируем в bytes32. И уже по этому хешу ищем комбинацию в таблице.

    mapping(bytes32 => EffectCombo) private effectCombos; // результирующий эффект потомка при скрещивании
    mapping(bytes32 => SideEffectCombo) private sideEffectCombos; // результируюший побочный эффект потомка

    // хранит коэффициенты, на которые умножается цена зелья в зависимости от его побочного эффекта.
    mapping(bytes32 => uint256) private sideEffectCoeff; // (значения в этом map хранятся от 0 до 100 - COEF_SCALE)






    // Событие записывается в лог блокчейна при создании нового зелья
    // indexed  позволяет фильтровать события по соответсвующему параметру (не читая полностью весь лог)
    // насколько я понял, при указании indexed - параметр помещается в топик, по топикам можно фильтровать события

    event PotionCreated(uint256 indexed id, address indexed owner, string name, uint256 power);
    



    // Событие по созданию НОВОГО ЗАДАНИЯ ИЛИ ПОРУЧЕНИЯ ОТ ГИЛЬДИИ  в логах блокчейна
    event QuestCreated(uint256 indexed questId, string title, string requiredEffect, uint256 minPower, uint256 minReputation);

    // Событие по выполнению задания от гильдии и выдача награды (награда в валюте и в репутации)
    event QuestCompleted(uint256 indexed questId, uint256 indexed potionId, address indexed player, uint256 rewardCurrency, uint256 rewardReputation);


    // Это я добавил модификатор доступа, дабы не кто иной из пользователей, кроме гильдии не мог вызывать функцию createQuests - по созданию поручения
    modifier onlyGuild() {
        require(msg.sender == guild, "Not guild");
        _; // оператор _ позволяет подставить код функции на его место, то есть здесь будет вызов функции createQuests() !!!
    }


    // По событиию выставления на продажу зелья
    event PotionListed(uint256 indexed potionId, address indexed seller, uint256 price);

    // Снятие с продажи
    event ListingCancelled(uint256 indexed potionId, address indexed seller);

    // Покупка зелья осуществилась
    event PotionBought(uint256 indexed potionId, address indexed seller, address indexed buyer, uint256 price);



    // external - одно из видимотсей функции - означает что функцию можно вызввать только извне контракта
    // public - к функции можно обращаться как снаружи так и внутри контракта
    // internal - к функции можно обращаться только внутри котракта и его наследников



    // Также в Solidity у параметров функций  есть data location - место хранения данных . Вроде всего 3 места:
    // memory - временное место хранения данных, данные хранятся только во время выполнения функции, после завершения работы функции память очищается
    // storage - постоянное место хранения данных, данные хранятся в блокчейне и доступны между вызовами функций
    // calldata - место хранения данных только для внешних вызовов функций, данные хранятся в calldata и не могут быть изменены внутри функции





    // !!!  mint - событие созданий нового токена(у нас зелья) и записывание его с привязкой к кошельку владельца
    function mintStarter(string calldata name, uint256 colorId, string calldata effect, uint256 power, uint256 durationSec) external returns (uint256 id) {
        

        id = potions.length;

        
        // Проверяем еще параметры зелья на корректность 
        require(bytes(name).length > 0, "Empty name");
        require(power >= MIN_POWER && power <= MAX_POWER, "Power out of range");
        require(durationSec >= MIN_DURATION_SEC && durationSec <= MAX_DURATION_SEC, "Duration out of range");


        potions.push(Potion({
            tokenId: id,
            name: name,
            colorId: colorId,
            effect: effect,
            sideEffect: "",
            rarity: "Common",
            power: power,
            durationSec: durationSec,
            price: BASE_PRICE,
            parentId1: NO_PARENT,  // !!!Это стартовое создание зелья, оно не имеет родителей, поэтому parentId1 и parentId2 = NO_PARENT
            parentId2: NO_PARENT,   // !!!Это стартовое создание зелья, оно не имеет родителей, поэтому parentId1 и parentId2 = NO_PARENT
            createdAt: block.timestamp
        }));

        potionToOwner[id] = msg.sender; // фиксиурем пользоватлея как владельца зелья

        // с помощью emit мы записываем событие в лог блокчейна, что создалось новое зелье с id, владельцем, именем и силой
        emit PotionCreated(id, msg.sender, name, power); 
    }




    // view здесь использую, потому что это как обычный геттер, то есть метод только возвращает, ничего не изменяет
    function totalPotions() external view returns (uint256) {
        return potions.length;
    }




    // по id получить инстанцию зелья
    function getPotion(uint256 id) external view returns (Potion memory) {
        return potions[id];
    }




    // кол-во Всех  заданий гильдии для игроков
    function totalQuests() external view returns (uint256) {
        return quests.length;
    }



    // (a,b,c) - это кортеж


    //  Поэтому я сделал так, что если colorA <= colorB, то mapping[colorA][colorB], иначе mapping[colorB][colorA].
    //  То всегда будет только одна комбинация цветов, без всякой симметрии - ФУНКЦИЯ getColorCombo()

    // Получение результата комбинации цветов двух зелий по id цветов
    function getColorCombo(uint256 colorA, uint256 colorB) public view returns (uint256 result, bool exists) {

        uint256 a = colorA;
        uint256 b = colorB;


        if (colorA > colorB) {
            a = colorB;
            b = colorA;
        }


        return (colorCombos[a][b], hasColorCombo[a][b]);
    }




    // ЭТО РАСЧЕТЫ КАЧЕСТВА, РЕДКОСТИ И тд. для ЗЕЛИЙ 

    // internal - к функции можно обращаться только внутри котракта и его наследников, 

    // Расчет качества зелья(от о до 100), исходя из мощности и времени действия, оцениваем числом
    function calculateQuality(uint256 power, uint256 durationSec) internal view returns (uint256) {


        uint256 currentPower = power;


        // Здесь на всякий случай ограничим силу зелья в пределах от 20 до 90
        if (currentPower < MIN_POWER) {
            currentPower = MIN_POWER;
        } 
        
        else if (currentPower > MAX_POWER) {
            currentPower = MAX_POWER;
        }


        // Время длительности зелья тоже ограничиваем (по концепции) от 60 до 600 секунд
        uint256 currenrDur = durationSec;

        if (currenrDur < MIN_DURATION_SEC) {
            currenrDur = MIN_DURATION_SEC;
        } 
        
        else if (currenrDur > MAX_DURATION_SEC) {
            currenrDur = MAX_DURATION_SEC;
        }



        // Исходя из формуллы в концепеции, посчитаем вклад силы и длительности зелья в качество зелья 
        // Считаем, насколько сила больше минимальной(20), умножаем на 100 и делим на дельту(разброс) силы
        // причем используем 35 - это половина делителя 70(разброс силы), 
        // это позволяет нам округлять до ближайшего целого числа, инчачк занижалосб все тоже
        // Тоже самое и с 270 = 540 / 2  - половина делителя 540 (дельты 600 - 60 = 540)

        uint256 powerContrib = ((currentPower - MIN_POWER) * 100 + 35) / (MAX_POWER - MIN_POWER);

        uint256 durationContrib = ((currenrDur - MIN_DURATION_SEC) * 100 + 270) / (MAX_DURATION_SEC - MIN_DURATION_SEC);


        // а это по нашей формулле из концепции - больше всего дает сила, меньше длительность зелья
        // также используем округление (половина делителя 100 = 50), на 100 делим дабы в процентах было(от 0 до 100)
        return (powerContrib * 60 + durationContrib * 40 + 50) / 100;
    }



    // По качеству зелья (от 0 до 100) определяем его редкость, по возрастанию Обычная, редкая, эпическая и легенданая
    function rarityFromQuality(uint256 quality) internal view returns (string memory) {


        if (quality < 40) {
            return "Common";
        }

        if (quality < 60) {
            return "Rare";
        }

        if (quality < 80) {
            return "Epic";
        }

        return "Legendary";

    }




    // Считаем ИТОГОВУЮ СТОИМОСТЬ ЗЕЛЬЯ В ЗАВИСИМОСТИ ОТ КАЧЕСТВА И ПОБОЧНОГО ЭФФЕКТА
    // Если коэффициент побочки не задан (0), берем 100 
    // И добавляем 5000 для округления при делении на 10000 (половина делителя)
    // keccak256 считает криптографичесий хэш от массива байт
    // по хешу уже определим кожфициент(ключом в map sideEffectCoeff являетя хеш от строки - названия побочного эффекта)

    function calculatePrice(uint256 quality, string memory sideEffect) internal view returns (uint256) {
        uint256 coeff = sideEffectCoeff[keccak256(bytes(sideEffect))];
        if (coeff == 0) {
            coeff = COEFF_SCALE;
        }
        return (BASE_PRICE * (100 + quality) * coeff + 5000) / 10000;
    }



    // Ограничиваем число в заданном диапазоне [minVal, maxVal], чтобы не вылететь за границы после бонусных эффектов всяких
    // и при других случаях. Сила должна быть от 20 д0 90, длительностьб от 60 до 600 - здесь надо ограничиватьб
    function clampUint(int256 val, uint256 minVal, uint256 maxVal) internal view returns (uint256) {
        if (val < int256(minVal)) {
            return minVal;
        }

        if (val > int256(maxVal)) {
            return maxVal;
        }

        return uint256(val);
    }



    // Делаем одинаковый ключ для пары строк, чтобы (a, b) и (b, a) давали один и тот же bytes32
    // Сначала хешируем обе строки, потом сравниваем хеши(первый хэш тот, кто меньше )
    // затем keccak256 вроде упаковывает в 64 байта, а затем пробразует в 32 байта
    //  Это и будет ключ для данной пары родителей

    function pairKey(string memory a, string memory b) internal view returns (bytes32) {

        bytes32 ha = keccak256(bytes(a)); // keccak256 как раз возвращает массив из 32 байт(bytes32)
        bytes32 hb = keccak256(bytes(b)); //  keccak256 как раз возвращает массив из 32 байт(bytes32)


        if (ha <= hb) {
            return keccak256(abi.encodePacked(ha, hb));
        }

        return keccak256(abi.encodePacked(hb, ha));
    }




    // Достаем первое слово из названия зелья до первого пробела
    // Если название зелья из одного слова состоит, то  вернем всю строку

    function firstWord(string memory text) internal view returns (string memory) {


        bytes memory b = bytes(text);
        uint256 i = 0;

        // идем пока пробел не встретим
        while (i < b.length && b[i] != bytes1(" ")) {
            i++;
        }

        // идем до пробела просто и присваиваем в новый массив байт
        bytes memory first = new bytes(i);
        for (uint256 j = 0; j < i; j++) {
            first[j] = b[j];
        }

        return string(first);
    }



    // Достаем второе слово из названия зелья
    // Если второго слова нет, то возвращаем пустую строку 
    function secondWord(string memory text) internal view returns (string memory) {


        bytes memory b = bytes(text);
        uint256 i = 0;


        while (i < b.length && b[i] != bytes1(" ")) {          // идем до пробела между первым и вторым словом
            i++;
        }

        // Соответсвено, если не дошли до пробела, то второго слова посто нет - возвращаем просто пустую строку
        if (i >= b.length) {
            return "";
        }


        uint256 start = i + 1;

        bytes memory second = new bytes(b.length - start);

        for (uint256 j = 0; j < second.length; j++) {
            second[j] = b[start + j];
        }

        return string(second);
    }



    // ЭТО ВЛИЯНИЕ ПОБОЧНЫХ ЭФФЕКТОВ НА ЦЕНУ . ВСЕ ПОБОЧНЫЕ ЭФФЕКТЫ ИМЕЮТ ОТРИЦАТЕЛЬНОЕ ВЛИЯНИЕ НА ЦЕНУ ЗЕЛЬЯ(СНИЖАЮТ ЕЕ)
    //  ПРОСТО В РАЗНОЙ СТЕПЕНИ
    // ЧЕМ СИЛЬГНЕЕ ОТРИЦАТЕЛЬНО ВОЗДЕЙСТВИЕ, ТЕМ МЕНЬШЕ КОЭФИЦИЕНТ, А ЗНАЧИТ И МЕНЬШЕ ЦЕНА ЗЕЛЬЯ

    function initSideEffectCoeffs() internal {

        sideEffectCoeff[keccak256(bytes(""))] = 100;   // Отсутствует

        sideEffectCoeff[keccak256(bytes("Weakness"))] = 92;  // Слабость

        sideEffectCoeff[keccak256(bytes("Slowness"))] = 92;  // Замедление

        sideEffectCoeff[keccak256(bytes("Darkness"))] = 90;  // Мрак

        sideEffectCoeff[keccak256(bytes("Mana Drain"))] = 90;  // Истощение маны

        sideEffectCoeff[keccak256(bytes("Heat"))] = 88;  // Жар

        sideEffectCoeff[keccak256(bytes("Poison"))] = 88;  // Отравление

        sideEffectCoeff[keccak256(bytes("Freezing"))] = 82;  // Замерзание

        sideEffectCoeff[keccak256(bytes("Stench"))] = 82;  // Вонь

        sideEffectCoeff[keccak256(bytes("Intoxication"))] = 80;  // Опьянение

        sideEffectCoeff[keccak256(bytes("Infection"))] = 78;  // Заражение

        sideEffectCoeff[keccak256(bytes("Potion Sickness"))] = 76;  // Послезельевая болезнь

        sideEffectCoeff[keccak256(bytes("Silence"))] = 74;  // Безмолвие
 
        sideEffectCoeff[keccak256(bytes("Bleeding"))] = 72;  // Кровотечение

        sideEffectCoeff[keccak256(bytes("Blindness"))] = 70;  // Слепота

        sideEffectCoeff[keccak256(bytes("Overheat"))] = 70;   // Перегрев

        sideEffectCoeff[keccak256(bytes("Frost Paralysis"))] = 66;  // Ледяной паралич

        sideEffectCoeff[keccak256(bytes("Exhaustion"))] = 64;   // Изнеможение

        sideEffectCoeff[keccak256(bytes("Toxic Infection"))] = 60;  // Токсичное заражение

        sideEffectCoeff[keccak256(bytes("Total Exhaustion"))] = 58;  // Полное изнеможение

        sideEffectCoeff[keccak256(bytes("Rot"))] = 56;  // Гниение

        sideEffectCoeff[keccak256(bytes("Thermal Shock"))] = 54;  // Температурный шок

        sideEffectCoeff[keccak256(bytes("Twilight Exhaustion"))] = 50;  // Сумеречное истощение

        sideEffectCoeff[keccak256(bytes("Magic Plague"))] = 46;  // Магическая чума

        sideEffectCoeff[keccak256(bytes("Pestilence"))] = 44;  // Моровая язва
    }




    // Ну здесь также устанавливаем цвет, первый ключ(внешний) должен бытбь меньше всегда чем второй, то есть colorIdA < colorIdB, если [A][B]
    function setColorCombo(uint256 colorA, uint256 colorB, uint256 result) internal {

        uint256 a = colorA;
        uint256 b = colorB;
        if (colorA > colorB) {
            a = colorB;
            b = colorA;
        }


        colorCombos[a][b] = result;
        hasColorCombo[a][b] = true;


    }





    // Здесь я постарался перенести ВСЕ КОМБИНАЦИИ ПО ЦВЕТАМ (Ульяна, проверь, пожалуйста!!!)
    function initColorCombos() internal {
        setColorCombo(1, 2, 2);
        setColorCombo(1, 3, 2);
        setColorCombo(1, 4, 11);
        setColorCombo(1, 5, 12);
        setColorCombo(1, 6, 13);
        setColorCombo(1, 7, 13);
        setColorCombo(1, 8, 1);
        setColorCombo(1, 9, 14);
        setColorCombo(1, 10, 15);
        setColorCombo(1, 11, 17);
        setColorCombo(1, 12, 13);
        setColorCombo(1, 13, 13);
        setColorCombo(1, 14, 2);
        setColorCombo(1, 15, 8);
        setColorCombo(1, 16, 2);
        setColorCombo(1, 17, 17);
        setColorCombo(1, 18, 2);
        setColorCombo(1, 19, 16);
        setColorCombo(1, 20, 12);
        setColorCombo(1, 21, 8);
        setColorCombo(1, 22, 15);
        setColorCombo(1, 23, 12);
        setColorCombo(1, 24, 13);
        setColorCombo(2, 3, 3);
        setColorCombo(2, 4, 11);
        setColorCombo(2, 5, 16);
        setColorCombo(2, 6, 12);
        setColorCombo(2, 7, 13);
        setColorCombo(2, 8, 17);
        setColorCombo(2, 9, 18);
        setColorCombo(2, 10, 15);
        setColorCombo(2, 11, 11);
        setColorCombo(2, 12, 2);
        setColorCombo(2, 13, 13);
        setColorCombo(2, 14, 14);
        setColorCombo(2, 15, 8);
        setColorCombo(2, 16, 14);
        setColorCombo(2, 17, 17);
        setColorCombo(2, 18, 14);
        setColorCombo(2, 19, 18);
        setColorCombo(2, 20, 21);
        setColorCombo(2, 21, 17);
        setColorCombo(2, 22, 11);
        setColorCombo(2, 23, 12);
        setColorCombo(2, 24, 15);
        setColorCombo(3, 4, 4);
        setColorCombo(3, 5, 19);
        setColorCombo(3, 6, 20);
        setColorCombo(3, 7, 12);
        setColorCombo(3, 8, 11);
        setColorCombo(3, 9, 9);
        setColorCombo(3, 10, 21);
        setColorCombo(3, 11, 11);
        setColorCombo(3, 12, 2);
        setColorCombo(3, 13, 13);
        setColorCombo(3, 14, 18);
        setColorCombo(3, 15, 11);
        setColorCombo(3, 16, 18);
        setColorCombo(3, 17, 2);
        setColorCombo(3, 18, 18);
        setColorCombo(3, 19, 9);
        setColorCombo(3, 20, 16);
        setColorCombo(3, 21, 11);
        setColorCombo(3, 22, 21);
        setColorCombo(3, 23, 16);
        setColorCombo(3, 24, 21);
        setColorCombo(4, 5, 5);
        setColorCombo(4, 6, 20);
        setColorCombo(4, 7, 20);
        setColorCombo(4, 8, 11);
        setColorCombo(4, 9, 19);
        setColorCombo(4, 10, 22);
        setColorCombo(4, 11, 11);
        setColorCombo(4, 12, 16);
        setColorCombo(4, 13, 21);
        setColorCombo(4, 14, 16);
        setColorCombo(4, 15, 21);
        setColorCombo(4, 16, 19);
        setColorCombo(4, 17, 11);
        setColorCombo(4, 18, 19);
        setColorCombo(4, 19, 19);
        setColorCombo(4, 20, 20);
        setColorCombo(4, 21, 21);
        setColorCombo(4, 22, 22);
        setColorCombo(4, 23, 19);
        setColorCombo(4, 24, 22);
        setColorCombo(5, 6, 6);
        setColorCombo(5, 7, 6);
        setColorCombo(5, 8, 21);
        setColorCombo(5, 9, 19);
        setColorCombo(5, 10, 22);
        setColorCombo(5, 11, 16);
        setColorCombo(5, 12, 20);
        setColorCombo(5, 13, 20);
        setColorCombo(5, 14, 23);
        setColorCombo(5, 15, 20);
        setColorCombo(5, 16, 23);
        setColorCombo(5, 17, 20);
        setColorCombo(5, 18, 19);
        setColorCombo(5, 19, 5);
        setColorCombo(5, 20, 20);
        setColorCombo(5, 21, 20);
        setColorCombo(5, 22, 20);
        setColorCombo(5, 23, 5);
        setColorCombo(5, 24, 20);
        setColorCombo(6, 7, 7);
        setColorCombo(6, 8, 15);
        setColorCombo(6, 9, 23);
        setColorCombo(6, 10, 24);
        setColorCombo(6, 11, 20);
        setColorCombo(6, 12, 6);
        setColorCombo(6, 13, 7);
        setColorCombo(6, 14, 12);
        setColorCombo(6, 15, 22);
        setColorCombo(6, 16, 20);
        setColorCombo(6, 17, 13);
        setColorCombo(6, 18, 23);
        setColorCombo(6, 19, 16);
        setColorCombo(6, 20, 6);
        setColorCombo(6, 21, 7);
        setColorCombo(6, 22, 24);
        setColorCombo(6, 23, 20);
        setColorCombo(6, 24, 24);
        setColorCombo(7, 8, 13);
        setColorCombo(7, 9, 23);
        setColorCombo(7, 10, 24);
        setColorCombo(7, 11, 13);
        setColorCombo(7, 12, 13);
        setColorCombo(7, 13, 7);
        setColorCombo(7, 14, 12);
        setColorCombo(7, 15, 13);
        setColorCombo(7, 16, 12);
        setColorCombo(7, 17, 13);
        setColorCombo(7, 18, 12);
        setColorCombo(7, 19, 23);
        setColorCombo(7, 20, 7);
        setColorCombo(7, 21, 7);
        setColorCombo(7, 22, 22);
        setColorCombo(7, 23, 12);
        setColorCombo(7, 24, 24);
        setColorCombo(8, 9, 16);
        setColorCombo(8, 10, 15);
        setColorCombo(8, 11, 11);
        setColorCombo(8, 12, 13);
        setColorCombo(8, 13, 13);
        setColorCombo(8, 14, 12);
        setColorCombo(8, 15, 15);
        setColorCombo(8, 16, 11);
        setColorCombo(8, 17, 8);
        setColorCombo(8, 18, 14);
        setColorCombo(8, 19, 16);
        setColorCombo(8, 20, 21);
        setColorCombo(8, 21, 21);
        setColorCombo(8, 22, 21);
        setColorCombo(8, 23, 11);
        setColorCombo(8, 24, 15);
        setColorCombo(9, 10, 22);
        setColorCombo(9, 11, 16);
        setColorCombo(9, 12, 23);
        setColorCombo(9, 13, 12);
        setColorCombo(9, 14, 18);
        setColorCombo(9, 15, 21);
        setColorCombo(9, 16, 16);
        setColorCombo(9, 17, 21);
        setColorCombo(9, 18, 9);
        setColorCombo(9, 19, 9);
        setColorCombo(9, 20, 19);
        setColorCombo(9, 21, 16);
        setColorCombo(9, 22, 20);
        setColorCombo(9, 23, 19);
        setColorCombo(9, 24, 22);
        setColorCombo(10, 11, 8);
        setColorCombo(10, 12, 15);
        setColorCombo(10, 13, 15);
        setColorCombo(10, 14, 12);
        setColorCombo(10, 15, 15);
        setColorCombo(10, 16, 22);
        setColorCombo(10, 17, 15);
        setColorCombo(10, 18, 21);
        setColorCombo(10, 19, 20);
        setColorCombo(10, 20, 24);
        setColorCombo(10, 21, 15);
        setColorCombo(10, 22, 22);
        setColorCombo(10, 23, 20);
        setColorCombo(10, 24, 24);
        setColorCombo(11, 12, 18);
        setColorCombo(11, 13, 14);
        setColorCombo(11, 14, 18);
        setColorCombo(11, 15, 17);
        setColorCombo(11, 16, 16);
        setColorCombo(11, 17, 8);
        setColorCombo(11, 18, 18);
        setColorCombo(11, 19, 16);
        setColorCombo(11, 20, 16);
        setColorCombo(11, 21, 16);
        setColorCombo(11, 22, 20);
        setColorCombo(11, 23, 19);
        setColorCombo(11, 24, 20);
        setColorCombo(12, 13, 13);
        setColorCombo(12, 14, 14);
        setColorCombo(12, 15, 8);
        setColorCombo(12, 16, 18);
        setColorCombo(12, 17, 1);
        setColorCombo(12, 18, 14);
        setColorCombo(12, 19, 4);
        setColorCombo(12, 20, 13);
        setColorCombo(12, 21, 13);
        setColorCombo(12, 22, 13);
        setColorCombo(12, 23, 6);
        setColorCombo(12, 24, 13);
        setColorCombo(13, 14, 12);
        setColorCombo(13, 15, 7);
        setColorCombo(13, 16, 14);
        setColorCombo(13, 17, 1);
        setColorCombo(13, 18, 14);
        setColorCombo(13, 19, 4);
        setColorCombo(13, 20, 7);
        setColorCombo(13, 21, 12);
        setColorCombo(13, 22, 20);
        setColorCombo(13, 23, 7);
        setColorCombo(13, 24, 7);
        setColorCombo(14, 15, 17);
        setColorCombo(14, 16, 18);
        setColorCombo(14, 17, 2);
        setColorCombo(14, 18, 9);
        setColorCombo(14, 19, 9);
        setColorCombo(14, 20, 19);
        setColorCombo(14, 21, 13);
        setColorCombo(14, 22, 13);
        setColorCombo(14, 23, 12);
        setColorCombo(14, 24, 13);
        setColorCombo(15, 16, 17);
        setColorCombo(15, 17, 8);
        setColorCombo(15, 18, 8);
        setColorCombo(15, 19, 4);
        setColorCombo(15, 20, 13);
        setColorCombo(15, 21, 8);
        setColorCombo(15, 22, 10);
        setColorCombo(15, 23, 13);
        setColorCombo(15, 24, 10);
        setColorCombo(16, 17, 8);
        setColorCombo(16, 18, 9);
        setColorCombo(16, 19, 9);
        setColorCombo(16, 20, 23);
        setColorCombo(16, 21, 19);
        setColorCombo(16, 22, 20);
        setColorCombo(16, 23, 20);
        setColorCombo(16, 24, 20);
        setColorCombo(17, 18, 2);
        setColorCombo(17, 19, 2);
        setColorCombo(17, 20, 3);
        setColorCombo(17, 21, 8);
        setColorCombo(17, 22, 21);
        setColorCombo(17, 23, 3);
        setColorCombo(17, 24, 7);
        setColorCombo(18, 19, 9);
        setColorCombo(18, 20, 3);
        setColorCombo(18, 21, 16);
        setColorCombo(18, 22, 22);
        setColorCombo(18, 23, 3);
        setColorCombo(18, 24, 20);
        setColorCombo(19, 20, 5);
        setColorCombo(19, 21, 20);
        setColorCombo(19, 22, 20);
        setColorCombo(19, 23, 5);
        setColorCombo(19, 24, 6);
        setColorCombo(20, 21, 22);
        setColorCombo(20, 22, 24);
        setColorCombo(20, 23, 20);
        setColorCombo(20, 24, 6);
        setColorCombo(21, 22, 10);
        setColorCombo(21, 23, 22);
        setColorCombo(21, 24, 10);
        setColorCombo(22, 23, 20);
        setColorCombo(22, 24, 10);
        setColorCombo(23, 24, 6);
    }




    // Записываем комбинацию двух основных эффектов в таблицу по паре ключей
    function setEffectCombo(string memory effectA, string memory effectB, string memory resultEffect, int256 powerBonus, int256 durationBonusSec) internal {

        bytes32 key = pairKey(effectA, effectB); // использйем нашу функцию для создания хеша результирующего эффекта из родительских эффектов


        effectCombos[key] = EffectCombo({

            exists: true,
            resultEffect: resultEffect,

            powerBonus: powerBonus,
            
            durationBonusSec: durationBonusSec
        });


    }

    // Записываем комбинацию двух побочных эффектов в таблицу по паре ключей
    function setSideEffectCombo(string memory sideA, string memory sideB, string memory resultSideEffect) internal {

        bytes32 key = pairKey(sideA, sideB);  // использйем нашу функцию для создания хеша результирующего побочного эффекта из родительских побочных эффектов

        sideEffectCombos[key] = SideEffectCombo({ 
            exists: true,
            resultSideEffect: resultSideEffect
        });

    }




    function initEffectAndSideCombos() internal {


        // ОСНОВНЫЕ ЭФФЕКТЫ!!!

        // Warmth - Согревание
        // Defense - Защита
        // Fire Resistance - Огнестойкость
        // Featherweight - Легкость
        // Speed - Скорость
        // Jump Boost - Прыгучесть
        // Water Breathing - Подводное дыхание
        // Slow Falling - Плавное падение
        // Night Vision - Ночное зрение
        // Invisibility - Невидимость
        // Regeneration - Регенерация
        // Fortification - Укрепление
        // Mana Regeneration - Восстановление маны
        // Arcane Empowerment - Волшебное усиление
        // Radiance - Сияние
        // Nature Sense - Природное чутье
        // Concentration - Концентрация
        // Resurrection - Воскрешение
        // Titan Armor - Броня титана
        // Whirlwind - Вихрь
        // Depth Current - Глубинный поток
        // Phantom Step - Призрачный шаг
        // Living Shield - Живой щит
        // Mana Spring - Источник магии
        // Sunbeam - Солнечный луч
        // Eagle Eye - Меткий глаз
        // Seal of Life - Печать жизни
        // Strength - Усиление
        // Berserker Rage - Ярость берсерка
        // Spirit Barrier - Барьер духа
        // Shadow Dash - Теневой рывок
        // Indestructibility - Несокрушимость
        // Storm Assault - Штормовой натиск
        // Ocean Shroud - Океанский покров
        // Wraith of Twilight - Призрак сумрака
        // Guardian of Life - Страж жизни
        // Arcane Surge - Арканный всплеск
        // Dawn Radiance - Сияние рассвета
        // Swift Archer - Стремительный стрелок
        // Mage Rebirth - Возрождение мага
        // Blood Vanguard - Кровавый авангард
        // Astral Shield - Астральный щит
        // Night Hunter - Ночной охотник
        // Eternal Colossus - Вечный колосс
        // Blade Tempest - Буря клинков
        // Abyss of Stillness - Бездна покоя
        // Lord of Aether - Владыка эфира
        // Solar Flight - Солнечный полет
        // Phantom Hunter - Фантомный охотник
        // Immortal Guardian - Бессмертный страж


        // ПОБОЧНЫЕ ЭФФЕКТЫ!!!:
        // Poison - Отравление
        // Heat - Жар
        // Stench - Вонь
        // Weakness - Слабость
        // Slowness - Замедление
        // Intoxication - Опьянение
        // Infection - Заражение
        // Mana Drain - Истощение маны
        // Potion Sickness - Послезельевая болезнь
        // Silence - Безмолвие
        // Bleeding - Кровотечение
        // Darkness - Мрак
        // Blindness - Слепота
        // Overheat - Перегрев
        // Freezing - Замерзание
        // Frost Paralysis - Ледяной паралич
        // Exhaustion - Изнеможение
        // Toxic Infection - Токсичное заражение
        


        setEffectCombo("Warmth", "Defense", "Fire Resistance", 4, 25);
        setEffectCombo("Featherweight", "Speed", "Jump Boost", 4, 25);
        setEffectCombo("Featherweight", "Water Breathing", "Slow Falling", 4, 25);
        setEffectCombo("Night Vision", "Featherweight", "Invisibility", 4, 25);
        setEffectCombo("Regeneration", "Defense", "Fortification", 4, 25);
        setEffectCombo("Mana Regeneration", "Warmth", "Arcane Empowerment", 4, 25);
        setEffectCombo("Warmth", "Featherweight", "Radiance", 4, 25);
        setEffectCombo("Nature Sense", "Speed", "Concentration", 4, 25);
        setEffectCombo("Regeneration", "Mana Regeneration", "Resurrection", 4, 25);
        setEffectCombo("Nature Sense", "Mana Regeneration", "Summoning", 4, 25);
        setEffectCombo("Nature Sense", "Night Vision", "Premonition", 4, 25);
        setEffectCombo("Nature Sense", "Defense", "Pacification", 4, 25);
        setEffectCombo("Nature Sense", "Regeneration", "Love", 4, 25);
        setEffectCombo("Strength", "Warmth", "Rage", 4, 25);
        setEffectCombo("Strength", "Featherweight", "Knockback", 4, 25);
        setEffectCombo("Featherweight", "Mana Regeneration", "Luck", 4, 25);
        setEffectCombo("Water Breathing", "Speed", "Water Agility", 4, 25);



        setEffectCombo("Regeneration", "Fortification", "Vitality", 8, 50);
        setEffectCombo("Regeneration", "Resurrection", "Second Wind", 8, 50);
        setEffectCombo("Strength", "Knockback", "Crushing Blow", 8, 50);
        setEffectCombo("Speed", "Jump Boost", "Acrobatics", 8, 50);
        setEffectCombo("Defense", "Knockback", "Mirror Barrier", 8, 50);
        setEffectCombo("Night Vision", "Premonition", "Night Sense", 8, 50);
        setEffectCombo("Mana Regeneration", "Arcane Empowerment", "Mana Flow", 8, 50);
        setEffectCombo("Invisibility", "Speed", "Shadow Step", 8, 50);
        setEffectCombo("Summoning", "Mana Regeneration", "Summoning Ritual", 8, 50);
        setEffectCombo("Rage", "Concentration", "Lethal Accuracy", 8, 50);
        setEffectCombo("Jump Boost", "Slow Falling", "Weightlessness", 8, 50);
        setEffectCombo("Pacification", "Love", "Charm", 8, 50);




        setEffectCombo("Defense", "Vitality", "Guardian of Life", 13, 100);
        setEffectCombo("Night Vision", "Shadow Step", "Wraith of Twilight", 13, 100);
        setEffectCombo("Nature Sense", "Charm", "Lord of Nature", 13, 100);
        setEffectCombo("Strength", "Mirror Barrier", "Retributive Barrier", 13, 100);
        setEffectCombo("Speed", "Lethal Accuracy", "Swift Archer", 13, 100);
        setEffectCombo("Mana Regeneration", "Second Wind", "Mage Rebirth", 13, 100);
        setEffectCombo("Warmth", "Weightlessness", "Solar Flight", 13, 100);
        setEffectCombo("Vitality", "Mana Flow", "Spring of Life", 13, 100);
        setEffectCombo("Acrobatics", "Shadow Step", "Phantom Maneuver", 13, 100);



        setEffectCombo("Wraith of Twilight", "Swift Archer", "Phantom Hunter", 17, 120);
        setEffectCombo("Guardian of Life", "Mage Rebirth", "Immortal Guardian", 17, 120);


        setSideEffectCombo("Poison", "Heat", "Stench");
        setSideEffectCombo("Weakness", "Slowness", "Intoxication");
        setSideEffectCombo("Poison", "Weakness", "Infection");
        setSideEffectCombo("Poison", "Mana Drain", "Potion Sickness");
        setSideEffectCombo("Weakness", "Mana Drain", "Silence");
        setSideEffectCombo("Weakness", "Heat", "Bleeding");
        setSideEffectCombo("Darkness", "Mana Drain", "Blindness");
        setSideEffectCombo("Heat", "Slowness", "Overheat");
        setSideEffectCombo("Slowness", "Freezing", "Frost Paralysis");

        setSideEffectCombo("Weakness", "Overheat", "Exhaustion");          
        setSideEffectCombo("Poison", "Infection", "Toxic Infection");         
        setSideEffectCombo("Weakness", "Intoxication", "Total Exhaustion");  
        setSideEffectCombo("Infection", "Stench", "Rot");                    
        setSideEffectCombo("Heat", "Frost Paralysis", "Thermal Shock");      

        setSideEffectCombo("Darkness", "Exhaustion", "Twilight Exhaustion");     
        setSideEffectCombo("Mana Drain", "Toxic Infection", "Magic Plague"); 
        setSideEffectCombo("Poison", "Rot", "Pestilence");


    }





    // САМО СКРЕЩИВАНИЕ ЗЕЛИЙ - СОЗДАНИЕ ПОТОМСТВЕННОГО ЗЕЛЬЯ ПО ТАБЛИЦКЕ ЦВЕТОВ, ЭФФЕКТОВ, ПОБОЧНЫХ ЭФФЕКТОВ
    // Тут была пробемма - максимум 16 локальных переменных можно в Forge EVM, а у нас было больше - компилятор выдавал ошибку
    // Поэтому как решение нашел указать via_ir = true в foundry.toml 
    //  Это вроде альтернативный способ компиляции Solidity кода в байткод EVM, который использует промежуточное представление на языке Yul
    function breedPotions(uint256 parentId1, uint256 parentId2, uint256 dominantId) external returns (uint256 id) {

        // На всякий случай проверки:
        require(parentId1 < potions.length && parentId2 < potions.length, "Invalid parent id");

        require(parentId1 != parentId2, "Same parent"); // на одинаковые родители тоже

        require(dominantId == parentId1 || dominantId == parentId2, "Invalid dominant id");

        // Проверим, что тот, кто скрещивает - точно является хозяином parentId1 и parentId2
        require(potionToOwner[parentId1] == msg.sender && potionToOwner[parentId2] == msg.sender, "It is Not owner");


        // Ну здесь я подумал, не должны стоять родители -зелья на продаже, если мы их скрещиваем
        require(!listings[parentId1].active && !listings[parentId2].active, "Parent listed");



        Potion memory p1 = potions[parentId1]; // Зелье-родитель 1
        Potion memory p2 = potions[parentId2]; // зелье-родитель 2




        // Определяем доминанта по выбору пользователя (dominantId)

        Potion memory dom = p1;
        Potion memory other = p2;

        if (dominantId == parentId2) {
            dom = p2;
            other = p1;
        }



        // по имени -  первое слово доминанта и  второе слово второго родителя
        string memory w1 = firstWord(dom.name);
        string memory w2 = secondWord(other.name);
        string memory childName = w1;


        if (bytes(w2).length > 0) { // на всякий, мало ли второй родитель =  без названия зелье
            childName = string(abi.encodePacked(w1, " ", w2));
        }


        // Цвет по таблице определяем 
        uint256 childColorId = dom.colorId;

        (uint256 comboColorId, bool colorExists) = getColorCombo(p1.colorId, p2.colorId);
        if (colorExists) {
            childColorId = comboColorId;
        }



        // Основной эффект и бонусы по силе и длительности 
        string memory childEffect = dom.effect; // по умолочанию эффект Наследуется от доминанта(если нет записи в таблице эффектов)
        int256 powerBonus = 0;
        int256 durationBonus = 0;

        EffectCombo memory effCombo = effectCombos[pairKey(p1.effect, p2.effect)];

        if (effCombo.exists) {
            childEffect = effCombo.resultEffect;
            powerBonus = effCombo.powerBonus;
            durationBonus = effCombo.durationBonusSec;
        }




        // ПОБОЧНЫЙ ЭФФЕКТ
        string memory childSideEffect = dom.sideEffect;
        SideEffectCombo memory sideCombo = sideEffectCombos[pairKey(p1.sideEffect, p2.sideEffect)]; 

        if (sideCombo.exists) { //  ну если комбинация есть просто ее из таблицы берем
            childSideEffect = sideCombo.resultSideEffect;
        }
        
        // если нет комбинации, то смотрим по силе , у кого больше того и берем

        else if (p1.power > p2.power) {
            childSideEffect = p1.sideEffect;
        }


        else if (p2.power > p1.power) {
            childSideEffect = p2.sideEffect;
        }





        // по силе и длителньости по формулле:  0.6 * dominant + 0.4 * other + бонус ИЗ таблицы
        int256 rawPower = (int256(dom.power) * 60 + int256(other.power) * 40 + 50) / 100 + powerBonus;
        int256 rawDuration = (int256(dom.durationSec) * 60 + int256(other.durationSec) * 40 + 50) / 100 + durationBonus;


        uint256 childPower = clampUint(rawPower, MIN_POWER, MAX_POWER);  // ну и ограничить полученные значении на всякий
        uint256 childDuration = clampUint(rawDuration, MIN_DURATION_SEC, MAX_DURATION_SEC);



        uint256 quality = calculateQuality(childPower, childDuration);  
        string memory rarity = rarityFromQuality(quality);
        uint256 price = calculatePrice(quality, childSideEffect);



        id = potions.length;
        potions.push(Potion({
            tokenId: id,
            name: childName,
            colorId: childColorId,
            effect: childEffect,
            sideEffect: childSideEffect,
            rarity: rarity,
            power: childPower,
            durationSec: childDuration,
            price: price,
            parentId1: parentId1,
            parentId2: parentId2,
            createdAt: block.timestamp
        }));



        potionToOwner[id] = msg.sender; // назначается владелец зелья 
        emit PotionCreated(id, msg.sender, childName, childPower);  // ну и с помощью оператора emit вызываем событие
    }








    // ТЕПЕРЬ ПО ПОРУЧЕНИЯМ ОТ ГИЛЬДИИ:


    // Создание нового поручения гильдии (доступно только гильдии)

    function createQuest(string calldata title, string calldata requiredEffect, uint256 minPower, uint256 minReputation, uint256 rewardCurrency, uint256 rewardReputation ) 
    external onlyGuild returns (uint256 questId) 

    {
        require(bytes(title).length > 0, "Empty title"); // Название не должно быть пустым
        require(bytes(requiredEffect).length > 0, "Empty required effect"); // Также должен быть обязательно требуемый основной эффект зелья
        require(minPower >= MIN_POWER && minPower <= MAX_POWER, "Power out of range"); // Ну и, например дабы сила требуемая была в диапозоне от 20 до 90


        questId = quests.length; 

        quests.push(Quest({ 
            title: title, 
            requiredEffect: requiredEffect, 
            minPower: minPower,
            minReputation: minReputation, 
            rewardCurrency: rewardCurrency, 
            rewardReputation: rewardReputation,
            active: true // сразу поручение активным становится
        }));


        emit QuestCreated(questId, title, requiredEffect, minPower, minReputation); 
    }



    // Выполнение поручения пользователем  с использованием конкретного зелья
    function completeQuest(uint256 questId, uint256 potionId) external {


        require(questId < quests.length, "Invalid quest id"); // САМОЕ ГЛАВНОЕ ДАБЫ ЗАДАНИЕ ТАКОЕ ВООБЩЕ СУЩЕСТВОВАЛО
        require(potionId < potions.length, "Invalid potion id"); // зелье тоже должно быть
        require(potionToOwner[potionId] == msg.sender, "It is Not owner"); // игрок должен владеть зельем

        require(!listings[potionId].active, "Potion listed"); // ДА, и зелье не может быть вытсавлено на продажу при выполнения задания!


        // storage - постоянное место хранения данных, данные хранятся в блокчейне и доступны между вызовами функций!!! 

        Quest storage q = quests[questId]; // из storage ссылку на поручение

        require(q.active, "Quest inactive"); // поручение к тому же должно быть активно



        Potion storage p = potions[potionId]; 

        require(reputation[msg.sender] >= q.minReputation, "Low reputation"); // Хватает ли репутации игроку
        require(p.power >= q.minPower, "Power too low"); // по силе зелье должно не быть меньшее требуемого


        // Так как в Solidity просто так нельзя сравнить две строки, то пришлось приводить сначала к массиву байт,
        // а затем брать криптографичский хеш , и хеши меж собой сравнивать. Но там длина хеша 32 байта(keccak256), поэтому коллизия почти невозможна
        require(keccak256(bytes(p.effect)) == keccak256(bytes(q.requiredEffect)), "Wrong effect"); //





        // По начислению награды:
        currencyBalance[msg.sender] += q.rewardCurrency; 
        reputation[msg.sender] += q.rewardReputation; 

        emit QuestCompleted(questId, potionId, msg.sender, q.rewardCurrency, q.rewardReputation); // Событие вызывается о завершении поручения
    }








    // Выставление на продажу
    function createListing(uint256 potionId, uint256 price) external {


        require(potionId < potions.length, "Invalid potion id"); // Существует ли вообще действительно ли такое зелье(если больше чем длина списка , то нет)
        require(potionToOwner[potionId] == msg.sender, "It is Not owner");


        require(price > 0, "Invalid price"); 
        require(!listings[potionId].active, "Already listed"); 



        listings[potionId] = Listing({
            seller: msg.sender, 
            price: price, 
            active: true 
        });


        emit PotionListed(potionId, msg.sender, price); 
    }




    // Отменить объявление
    function cancelListing(uint256 potionId) external {

        require(potionId < potions.length, "Invalid potion id"); // Существует ли вообще действительно ли такое зелье(если больше чем длина списка , то нет)

        Listing storage listing = listings[potionId]; 


        require(listing.active, "Not listed"); // 
        require(listing.seller == msg.sender, "Not seller"); 


        listing.active = false; 

        emit ListingCancelled(potionId, msg.sender); 
    }






    // само событие покупки зелья покупателем у продавца
    function buyPotion(uint256 potionId) external {


        require(potionId < potions.length, "Invalid potion id");

        Listing storage listing = listings[potionId];


        require(listing.active, "Not listed"); 
        require(listing.seller != msg.sender, "Cannot buy own potion"); // ЧТОБЫ СВОИ СОБСТВЕННЫЕ ЛОТЫ НЕ ПОКУПАЛИ!!!

        // На всякий случай сверяем ТЕКУЩЕГО ВЛАДЕЛЬЦА
        require(potionToOwner[potionId] == listing.seller, "Seller no longer owner"); 



        uint256 price = listing.price;
        address seller = listing.seller; //


        require(currencyBalance[msg.sender] >= price, "Not enough foreign currency"); 


        listing.active = false;

        // У покупателя баланс в минус, у продацва в плюс, ну и владельца зелья меняем

        currencyBalance[msg.sender] -= price;
        currencyBalance[seller] += price;  
        
        potionToOwner[potionId] = msg.sender;



        emit PotionBought(potionId, seller, msg.sender, price); 

    }


    // По подключению frontend к MetaMask и в принципе деплою:
    // Anvil - это локальный  блокчейн на компьютере (он уже входит в Foundry)
    // Мы подняли с помощью него локальную сеть  (127.0.0.1:8545, Chain ID 31337 -id сети ) с уже готовыми кошелькам
    // для ребят - не закрывайте окно терминала где запустили командой anvil - иначе сет закроется!!!

    // MetaMask - расширение - кошелёк в браузере, фактически выполняет подписание транзакицй своей подписью цифровой


    // ethers.js - библиотека, которая берёт  MetaMask и  подставляет адрес контракта и  ABI и позволяет вызывать функции из нашего контракта Alchemy
    // То есть нужная для взаимодействия с блокчейном из JavaScript

    // ABI - Application Binary Interface -  это описание интерфейса контракта в JSON
    // то есть какие у него функции,  какие события есть.  То есть с помощью ethers.js контракт как я понял конвертируется условно в json

    // ABI генерирует компилятор Solidity. Вроде при  forge build -  Foundry компилирует Alchemy.sol и результат записывает в Alchemy.json



    // !!!! в файле frontend/src/web3/contract.js есть функция connectWallet - там мы подключаем MetaMask при помощи ethers.js 
    // и с помпощью MetaMask подключаем наш контракт Alchemy по адресу CONTRACT_ADDRESS( поле DEPLOY_TO, когда я задеплоил контракт)

    // Момент - как мы храним валюту, я добавил еще один стор(папка store) для хранение как бы в LocalStorage
}
