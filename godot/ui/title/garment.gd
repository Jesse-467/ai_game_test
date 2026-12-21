extends RefCounted
## Patterns are traced in the coordinates of the 1672×941 cover illustration.
## Edges stay independent where the scarf splits. The belt and bag are a
## separate, fixed foreground piece, in front of the coat and behind the tails.
const ART_SIZE := Vector2(1672, 941)
const ORIGIN := Vector2(1170, 550)
const PANEL_SIZE := Vector2i(560, 480)
const COAT := [
	[1290,420],[1327,419],[1350,428],[1363,482],[1363,557],[1362,593],[1356,615],
	[1349,641],[1336,665],[1321,686],[1315,698],[1308,708],[1292,725],[1282,720],
	[1273,727],[1261,747],[1247,754],[1230,752],[1231,746],[1213,742],[1216,732],
	[1225,721],[1217,715],[1201,716],[1186,737],[1173,740],[1177,728],[1166,735],
	[1151,737],[1141,726],[1128,720],[1124,733],[1127,742],[1119,734],[1115,724],
	[1113,710],[1119,704],[1134,704],[1142,693],[1131,679],[1116,672],[1111,681],
	[1102,685],[1090,679],[1093,656],[1080,651],[1066,654],[1053,665],[1046,678],
	[1040,667],[1042,655],[1048,644],[1061,630],[1077,613],[1097,599],[1129,588],
	[1147,581],[1178,561],[1206,544],[1223,521],[1233,503],[1251,471],[1262,446],[1273,433]
]
const BAG := [
	[1356,423],[1370,433],[1374,449],[1366,479],[1365,505],[1365,529],[1369,554],
	[1365,570],[1353,580],[1326,584],[1296,583],[1273,575],[1261,565],[1264,542],
	[1279,524],[1286,520],[1285,506],[1296,504],[1305,507],[1314,485],[1326,461],[1330,439]
]
const SCARF := [
	[1351,421],[1337,428],[1321,439],[1302,451],[1281,457],[1258,469],[1244,478],
	[1224,485],[1200,487],[1181,485],[1160,481],[1141,478],[1120,481],[1137,475],
	[1164,469],[1190,466],[1214,463],[1241,453],[1267,444],[1285,433],[1293,412],
	[1300,402],[1317,402],[1335,404],[1345,410]
]
const LOWER_TAIL := [
	[1260,453],[1245,474],[1220,484],[1198,486],[1176,481],[1156,486],[1135,498],
	[1116,522],[1102,542],[1087,551],[1078,556],[1066,555],[1050,565],[1037,565],
	[1024,570],[1015,572],[1023,563],[1038,557],[1040,548],[1023,543],[1012,550],
	[1003,548],[996,538],[984,531],[965,536],[952,537],[967,528],[982,523],
	[998,526],[1015,532],[1038,525],[1052,517],[1072,512],[1095,503],[1113,486],
	[1130,481],[1154,474],[1187,469],[1211,463],[1234,456]
]
const UPPER_TAIL := [
	[1303,421],[1284,437],[1267,442],[1244,445],[1226,440],[1210,436],[1185,434],
	[1163,437],[1146,446],[1132,459],[1115,455],[1107,461],[1126,461],[1137,465],
	[1155,453],[1172,450],[1191,456],[1210,462],[1249,456],[1289,443],[1319,425]
]
const RIBBON := [
	[1314,354],[1300,364],[1289,381],[1276,391],[1260,390],[1247,387],[1239,392],
	[1233,401],[1242,395],[1252,392],[1267,395],[1258,403],[1271,399],[1286,391],
	[1295,381],[1305,362]
]
const WISP := [
	[1307,354],[1296,364],[1289,370],[1274,377],[1256,376],[1243,381],[1257,379],
	[1276,382],[1292,374],[1301,365]
]


static func make(points: Array, depth: float, subdivisions: int) -> ArrayMesh:
	var polygon := PackedVector2Array()
	for point in points:
		polygon.append(Vector2(point[0], point[1]))
	var triangle_indices := Geometry2D.triangulate_polygon(polygon)
	var faces := PackedVector2Array()
	for i in range(0, triangle_indices.size(), 3):
		_split(polygon[triangle_indices[i]], polygon[triangle_indices[i + 1]],
			polygon[triangle_indices[i + 2]], subdivisions, faces)
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var vertices_by_position := {}
	for point in faces:
		if not vertices_by_position.has(point):
			vertices_by_position[point] = vertices.size()
			var local := point - ORIGIN
			vertices.append(Vector3(local.x, -local.y, depth))
			uv.append(point / ART_SIZE)
		indices.append(vertices_by_position[point])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _split(a: Vector2, b: Vector2, c: Vector2, levels: int, faces: PackedVector2Array) -> void:
	if levels == 0:
		faces.append(a)
		faces.append(b)
		faces.append(c)
		return
	var ab := (a + b) * 0.5
	var ac := (a + c) * 0.5
	var bc := (b + c) * 0.5
	_split(a, ab, ac, levels - 1, faces)
	_split(ab, b, bc, levels - 1, faces)
	_split(ac, bc, c, levels - 1, faces)
	_split(ab, bc, ac, levels - 1, faces)
