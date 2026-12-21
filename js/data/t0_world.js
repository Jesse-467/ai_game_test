window.HanMo = window.HanMo || {};

window.HanMo.T0_MAP_LAYOUT = [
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
];

window.HanMo.T0_SOLID_TILES = new Set(['T', 'W', 'B', 'H', 'P']);

window.HanMo.T0_NPCS = [
  {
    id: 'su_qingyi', name: '苏清漪', title: '同门师姐', x: 11, y: 4,
    palette: { cloak: '#2d6e5a', robe: '#f0ece1', hair: '#211c1a', accent: '#7ce0b2' },
    badge: '主线', visible: () => true
  },
  {
    id: 'innkeeper', name: '老赵掌柜', title: '醉雪客栈东家', x: 7, y: 4,
    palette: { cloak: '#5e4430', robe: '#c9b79c', hair: '#69625b', accent: '#d9a441' },
    badge: '传闻', visible: () => true
  },
  {
    id: 'daoist_wanderer', name: '青衣游方道', title: '隐世奇人', x: 16, y: 4,
    palette: { cloak: '#355c6e', robe: '#d9d3c3', hair: '#262321', accent: '#86c5e0' },
    badge: '奇遇', visible: () => true
  },
  {
    id: 'ambush_scout', name: '黄巾暗桩', title: '形迹可疑的蒙面人', x: 10, y: 9,
    palette: { cloak: '#8a6b24', robe: '#3b3227', hair: '#1a1612', accent: '#e0be53' },
    badge: '战斗', visible: (state) => state.t0Stage === 1
  },
  {
    id: 'shi_a', name: '史阿', title: '王越亲传弟子', x: 15, y: 9,
    palette: { cloak: '#6e231e', robe: '#2e2926', hair: '#171514', accent: '#e3b256' },
    badge: '主线', visible: (state) => state.t0Stage >= 2
  },
  {
    id: 'xuanfu_boss', name: '玄符道人', title: '太平道渠帅暗使', x: 19, y: 10,
    palette: { cloak: '#591b24', robe: '#c9a64d', hair: '#e8e2d5', accent: '#ffcf5c' },
    badge: '决战', visible: (state) => state.t0Stage === 3
  },
  {
    id: 'chest_sword', name: '行囊木箱', title: '客栈墙角', x: 5, y: 6,
    isChest: true, badge: '宝箱', visible: (state) => !state.openedChests['chest_sword']
  }
];
