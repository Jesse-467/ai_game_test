window.HanMo = window.HanMo || {};

// 九州行脚地图与三张精致像素箱庭（24×15 瓦片，每格 40px = 960×600）
// 瓦片图例：
// 'S' 雪地/春草  'R' 青石/黄土道  'T' 雪松/桃树/战林(阻)  'W' 墙/军帐(阻)  'F' 木地板/营地平地
// 'D' 门/营口  'B' 桌/兵器架(阻)  'H' 火盆/烽火篝火(阻·发光)  'P' 栅栏(阻)
// 'A' 溪水(阻·波光)  'G' 木桥(通)  'K' 帅旗(阻·飘动)

window.HanMo.SOLID_TILES = new Set(['T', 'W', 'B', 'H', 'P', 'A', 'K']);

window.HanMo.MAPS = {
  zhuojun_inn: {
    id: 'zhuojun_inn',
    name: '幽州 · 涿郡醉雪客栈',
    region: '幽州·涿郡',
    unlockSeason: 'T0',
    desc: '燕赵北道上的江湖客栈，三教九流汇集之地。T0 序章起点，T1 战时可在此补给并偶遇涿郡义勇。',
    signTitle: '醉 雪 客 栈',
    signPos: { x: 11, y: 7 },
    spawn: { x: 11, y: 6 },
    theme: (state) => (state.currentSeason === 'T0' ? 'winter' : 'spring_inn'),
    layout: [
      'TTTTTTTTTTTTTTTTTTTTTTTT',
      'TTSSWWWWWWWWWWWWWWWSSSTT',
      'TSSSWFFFFFFFFFFFFFWSSSTT',
      'TSSSWFBBBFFFFFFHFFWSSSTT',
      'TSSSWFFFFFFFFFFFFFWSSSTT',
      'TSSSWFFBFBFFFBFFFFWSSSTT',
      'TSSSWFFFFFFFFFFFFFWSSSTT',
      'TSSSWWWWWWDDWWWWWWWSSSTT',
      'TSSSSSSSSRDDSSSSSSPPSTTT',
      'RRRRRRRRRRRRRRRRRRRRRRRR',
      'RRRRRRRRRRRRRRRRRRRRRRRR',
      'TTSSSSSSSRRRSSSSSSSSSTTT',
      'TTTSSSSSSRRRSSSSSSSTTTTT',
      'TTTTTSSSSRRRSSSSTTTTTTTT',
      'TTTTTTTTTTTTTTTTTTTTTTTT'
    ],
    npcs: [
      {
        id: 'su_qingyi', name: '苏清漪', title: '同门师姐', x: 11, y: 4, spriteStyle: 'maiden',
        palette: { cloak: '#2d6e5a', robe: '#f0ece1', hair: '#211c1a', accent: '#7ce0b2' },
        badge: (s) => (s.currentSeason === 'T0' && (s.t0Stage === 0 || s.t0Stage === 4) ? '主线' : '同行'),
        visible: (s) => s.currentSeason === 'T0'
      },
      {
        id: 'innkeeper', name: '老赵掌柜', title: '醉雪客栈东家', x: 7, y: 4, spriteStyle: 'armored',
        palette: { cloak: '#5e4430', robe: '#c9b79c', hair: '#69625b', accent: '#d9a441' },
        badge: () => '传闻',
        visible: () => true
      },
      {
        id: 'inn_merchant', name: '燕赵货郎', title: '行脚商贩', x: 14, y: 4, spriteStyle: 'swordsman',
        palette: { cloak: '#6b4f2a', robe: '#d9ccb2', hair: '#302820', accent: '#f0c456' },
        badge: () => '商铺',
        visible: () => true
      },
      {
        id: 'daoist_wanderer', name: '青衣游方道', title: '隐世奇人', x: 16, y: 5, spriteStyle: 'daoist',
        palette: { cloak: '#355c6e', robe: '#d9d3c3', hair: '#262321', accent: '#86c5e0' },
        badge: (s) => (s.worldFlags.FLAG_T0_WON_DAOIST_DUEL ? '高人' : '奇遇'),
        visible: () => true
      },
      {
        id: 'ambush_scout', name: '黄巾暗桩', title: '形迹可疑的蒙面人', x: 10, y: 9, spriteStyle: 'swordsman',
        palette: { cloak: '#8a6b24', robe: '#3b3227', hair: '#1a1612', accent: '#e0be53' },
        badge: () => '战斗',
        visible: (s) => s.currentSeason === 'T0' && s.t0Stage === 1
      },
      {
        id: 'shi_a', name: '史阿', title: '王越亲传弟子', x: 15, y: 9, spriteStyle: 'swordsman',
        palette: { cloak: '#6e231e', robe: '#2e2926', hair: '#171514', accent: '#e3b256' },
        badge: () => '主线',
        visible: (s) => s.currentSeason === 'T0' && s.t0Stage >= 2
      },
      {
        id: 'xuanfu_boss', name: '玄符道人', title: '太平道渠帅暗使', x: 19, y: 10, spriteStyle: 'daoist', isBoss: true,
        palette: { cloak: '#591b24', robe: '#c9a64d', hair: '#e8e2d5', accent: '#ffcf5c' },
        badge: () => '决战',
        visible: (s) => s.currentSeason === 'T0' && s.t0Stage === 3
      },
      {
        id: 't1_guanyu', name: '关羽·张飞', title: '涿郡起兵豪杰', x: 12, y: 10, spriteStyle: 'armored',
        palette: { cloak: '#1f613f', robe: '#264f3a', hair: '#141210', accent: '#f2c963' },
        badge: (s) => (s.worldFlags.FLAG_T1_LIUBEI_SPAR ? '豪杰' : '切磋'),
        visible: (s) => s.currentSeason === 'T1'
      },
      {
        id: 'chest_sword', name: '机簧行囊箱', title: '客栈墙角', x: 5, y: 6, isChest: true,
        badge: () => '机关',
        visible: (s) => !s.openedChests['chest_sword']
      },
      {
        id: 'sign_worldmap', name: '官道路碑', title: '通往九州各郡', x: 22, y: 9, isSign: true,
        badge: () => '行脚',
        visible: (s) => s.currentSeason !== 'T0' || s.t0Stage >= 4
      }
    ]
  },

  changshan_village: {
    id: 'changshan_village',
    name: '幽州 · 常山真定村',
    region: '幽州·常山',
    unlockSeason: 'T1',
    desc: '春雪初融的常山村落，黄巾流寇正欲劫粮。常山青年赵子龙持枪独守村口，亟待援手。',
    signTitle: '常 山 村 落',
    signPos: { x: 12, y: 2 },
    spawn: { x: 3, y: 9 },
    theme: () => 'spring_village',
    layout: [
      'TTTTTTTTTTTTAAATTTTTTTTT',
      'TTSSWWWWWWSSAAASSSSTTTTT',
      'TSSSWFFFFWSSAAASWWWWWSTT',
      'TSSSWFBFFWSSAAASWFFFWSTT',
      'TSSSWWWDDWSSAAASWWDWWSTT',
      'TSSSSSSSSSSSAAASSSSSSSTT',
      'TSSSSSSSSSSSAAASSSSSSSTT',
      'TSSSSSSSPPPPAAASSSSSSSTT',
      'RRRRRRRRRRRRGGGRRRRRRRRR',
      'RRRRRRRRRRRRGGGRRRRRRRRR',
      'TSSSSSSSSSSSAAASSSPPSTTT',
      'TTSSSSSSSSSSAAASSSSSSTTT',
      'TTTSSSTSSSSSAAASSTTSSTTT',
      'TTTTTTSSSSSSAAASSSSTTTTT',
      'TTTTTTTTTTTTAAATTTTTTTTT'
    ],
    npcs: [
      {
        id: 't1_zhaoyun', name: '赵云（子龙）', title: '常山青年豪杰', x: 15, y: 8, spriteStyle: 'spearman',
        palette: { cloak: '#2d577a', robe: '#f2f4f7', hair: '#18181a', accent: '#78d2f5' },
        badge: () => '招募',
        visible: (s) => !s.worldFlags.FLAG_T1_ZHAOYUN_JOINED
      },
      {
        id: 't1_injured_elder', name: '负伤老丈', title: '常山村乡老', x: 7, y: 5, spriteStyle: 'daoist',
        palette: { cloak: '#665b4d', robe: '#c9bfa8', hair: '#d9d4c7', accent: '#b8a78c' },
        badge: (s) => (s.worldFlags.FLAG_T1_HEALED_ELDER ? '感恩' : '医术'),
        visible: () => true
      },
      {
        id: 'chest_waterwheel', name: '受损水车机括', title: '溪畔水利机关', x: 16, y: 6, isChest: true,
        badge: () => '机关',
        visible: (s) => !s.openedChests['chest_waterwheel']
      },
      {
        id: 'sign_worldmap_cs', name: '出村路碑', title: '返回行脚大地图', x: 2, y: 9, isSign: true,
        badge: () => '行脚',
        visible: () => true
      }
    ]
  },

  guangzong_camp: {
    id: 'guangzong_camp',
    name: '冀州 · 广宗北军大营',
    region: '冀州·广宗',
    unlockSeason: 'T1',
    desc: '北中郎将卢植围困黄巾主力的前线大营。帅旗猎猎、烽烟四起，墨衡、周仓与人公将军张梁皆在此地！',
    signTitle: '北 军 帅 帐',
    signPos: { x: 10, y: 3 },
    spawn: { x: 3, y: 9 },
    theme: () => 'war_camp',
    layout: [
      'TTTTTTTTTTTTTTTTTTTTTTTT',
      'TTPPWWWWWWWKWWWWWWPPSTTT',
      'TPPFFFFFFFFFFFFFFFFFPSTT',
      'TPPFHFFFBFFFFBFFFHFFPSTT',
      'TPPFFFFFFFFFFFFFFFFFPSTT',
      'TPPFBFFFFFFFFFFFFBFFPSTT',
      'TPPFFFFFFFFFFFFFFFFFPSTT',
      'TTPPPPPDDDDDDDDPPPPPPTTT',
      'RRRRRRRRRRRRRRRRRRRRRRRR',
      'RRRRRRRRRRRRRRRRRRRRRRRR',
      'TSSSSSSSSSSSHSSSSSSSSSTT',
      'TTSSSSPPSSSSSSSSPPSSSTTT',
      'TTTSSSSSSSSSSSSSSSSSTTTT',
      'TTTTTSSSSSSSSSSSSSTTTTTT',
      'TTTTTTTTTTTTTTTTTTTTTTTT'
    ],
    npcs: [
      {
        id: 't1_luzhi', name: '卢植（子干）', title: '北中郎将·汉末名儒', x: 10, y: 4, spriteStyle: 'armored',
        palette: { cloak: '#7a2520', robe: '#e0d6c2', hair: '#9e978b', accent: '#f2c963' },
        badge: () => '主线',
        visible: () => true
      },
      {
        id: 't1_moheng', name: '墨衡', title: '墨家机关游侠', x: 6, y: 5, spriteStyle: 'armored',
        palette: { cloak: '#3f4959', robe: '#4f3e2e', hair: '#26211e', accent: '#8cbce8' },
        badge: () => '招募',
        visible: (s) => !s.worldFlags.FLAG_T1_MOHENG_JOINED
      },
      {
        id: 'camp_quartermaster', name: '北军军需官', title: '神兵与兵法补给', x: 15, y: 5, spriteStyle: 'armored',
        palette: { cloak: '#4d5866', robe: '#c7bda8', hair: '#292521', accent: '#d9b259' },
        badge: () => '军需',
        visible: () => true
      },
      {
        id: 't1_zhoucang', name: '周仓', title: '黄巾义士', x: 14, y: 11, spriteStyle: 'armored',
        palette: { cloak: '#6b471d', robe: '#2e241b', hair: '#171310', accent: '#f0c55b' },
        badge: (s) => (s.worldFlags.FLAG_T1_ZHOUCANG_TRUST ? '知己' : '伏笔'),
        visible: () => true
      },
      {
        id: 't1_zhangliang', name: '人公将军·张梁', title: '太平道三公 Boss', x: 20, y: 9, spriteStyle: 'daoist', isBoss: true,
        palette: { cloak: '#80231b', robe: '#e0b84c', hair: '#1a1612', accent: '#ffe77a' },
        badge: () => '决战',
        visible: (s) => s.t1Stage >= 1 && !s.worldFlags.FLAG_T1_ZHANGLIANG_DEFEATED
      },
      {
        id: 'sign_worldmap_gz', name: '大营辕门', title: '打开九州行脚图', x: 2, y: 9, isSign: true,
        badge: () => '行脚',
        visible: () => true
      }
    ]
  }
};
