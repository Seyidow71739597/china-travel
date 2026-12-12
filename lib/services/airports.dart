/// Çin'deki büyük havalimanları (IATA). Koordinatlar WGS-84, yaklaşık (≈1–2 km).
class Airport {
  const Airport(this.code, this.name, this.city, this.lat, this.lng);
  final String code;
  final String name;
  final String city;
  final double lat;
  final double lng;
}

const kAirports = [
  Airport('PEK', 'Beijing Capital', 'Beijing', 40.0799, 116.6031),
  Airport('PKX', 'Beijing Daxing', 'Beijing', 39.5098, 116.4105),
  Airport('PVG', 'Shanghai Pudong', 'Shanghai', 31.1443, 121.8083),
  Airport('SHA', 'Shanghai Hongqiao', 'Shanghai', 31.1979, 121.3363),
  Airport('CAN', 'Guangzhou Baiyun', 'Guangzhou', 23.3924, 113.2988),
  Airport('SZX', "Shenzhen Bao'an", 'Shenzhen', 22.6393, 113.8107),
  Airport('HKG', 'Hong Kong', 'Hong Kong', 22.3080, 113.9185),
  Airport('CTU', 'Chengdu Shuangliu', 'Chengdu', 30.5785, 103.9471),
  Airport('TFU', 'Chengdu Tianfu', 'Chengdu', 30.3197, 104.4450),
  Airport('CKG', 'Chongqing Jiangbei', 'Chongqing', 29.7192, 106.6417),
  Airport('KMG', 'Kunming Changshui', 'Kunming', 25.1019, 102.9292),
  Airport('XIY', "Xi'an Xianyang", "Xi'an", 34.4471, 108.7516),
  Airport('HGH', 'Hangzhou Xiaoshan', 'Hangzhou', 30.2295, 120.4344),
  Airport('YIW', 'Yiwu', 'Yiwu', 29.3447, 120.0322),
  Airport('NGB', 'Ningbo Lishe', 'Ningbo', 29.8267, 121.4619),
  Airport('WNZ', 'Wenzhou Longwan', 'Wenzhou', 27.9122, 120.8522),
  Airport('URC', 'Urumqi Diwopu', 'Urumqi', 43.9071, 87.4742),
  Airport('NKG', 'Nanjing Lukou', 'Nanjing', 31.7420, 118.8620),
  Airport('WUH', 'Wuhan Tianhe', 'Wuhan', 30.7838, 114.2081),
  Airport('XMN', 'Xiamen Gaoqi', 'Xiamen', 24.5440, 118.1277),
  Airport('CSX', 'Changsha Huanghua', 'Changsha', 28.1892, 113.2196),
  Airport('TAO', 'Qingdao Jiaodong', 'Qingdao', 36.3614, 120.0886),
  Airport('TSN', 'Tianjin Binhai', 'Tianjin', 39.1244, 117.3462),
  Airport('SHE', 'Shenyang Taoxian', 'Shenyang', 41.6398, 123.4834),
  Airport('HRB', 'Harbin Taiping', 'Harbin', 45.6234, 126.2503),
  Airport('DLC', 'Dalian Zhoushuizi', 'Dalian', 38.9657, 121.5386),
  Airport('CGO', 'Zhengzhou Xinzheng', 'Zhengzhou', 34.5197, 113.8409),
  Airport('NNG', 'Nanning Wuxu', 'Nanning', 22.6083, 108.1722),
  Airport('HAK', 'Haikou Meilan', 'Haikou', 19.9349, 110.4590),
  Airport('SYX', 'Sanya Phoenix', 'Sanya', 18.3029, 109.4122),
  Airport('FOC', 'Fuzhou Changle', 'Fuzhou', 25.9351, 119.6632),
  Airport('TNA', 'Jinan Yaoqiang', 'Jinan', 36.8572, 117.2160),
  Airport('KWE', 'Guiyang Longdongbao', 'Guiyang', 26.5385, 106.8008),
  Airport('LHW', 'Lanzhou Zhongchuan', 'Lanzhou', 36.5152, 103.6203),
];

/// Ad, şehir ya da koda göre; boş sorgu hepsini verir.
List<Airport> searchAirports(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return kAirports;
  return [
    for (final a in kAirports)
      if (a.code.toLowerCase().contains(q) || a.name.toLowerCase().contains(q) || a.city.toLowerCase().contains(q)) a,
  ];
}
