import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() => runApp(MyApp());

/// ===============================
/// APP PRINCIPAL
/// ===============================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestión de Usuarios - Juan Esteban Henao',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: FormularioPage(),
    );
  }
}

/// ===============================
/// PÁGINA PRINCIPAL - FORMULARIO
/// ===============================
class FormularioPage extends StatefulWidget {
  const FormularioPage({super.key});

  @override
  State<FormularioPage> createState() => _FormularioPageState();
}

class _FormularioPageState extends State<FormularioPage> {
  // -------------------------------
  // CONTROLADORES DE CAMPOS
  // -------------------------------
  final TextEditingController _documentoController = TextEditingController();
  final TextEditingController _nombresController = TextEditingController();
  final TextEditingController _apellidosController = TextEditingController();

  // -------------------------------
  // BASE DE DATOS Y LISTA DE USUARIOS
  // -------------------------------
  List<Map<String, dynamic>> _usuarios = [];
  late Database db;
  bool mostrarLista = false; // controla si se muestra la lista

  @override
  void initState() {
    super.initState();
    inicializarDB();
  }

  /// ===============================
  /// INICIALIZAR BASE DE DATOS
  /// ===============================
  Future<void> inicializarDB() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'usuarios_interactivo.db');

    db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE usuarios (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            documento TEXT UNIQUE,
            nombres TEXT,
            apellidos TEXT
          )
        ''');
      },
    );

    await cargarUsuarios();
  }

  /// ===============================
  /// CARGAR USUARIOS
  /// ===============================
  Future<void> cargarUsuarios() async {
    final data = await db.query('usuarios', orderBy: 'id DESC');
    setState(() => _usuarios = data);
  }

  /// ===============================
  /// GUARDAR USUARIO
  /// ===============================
  Future<void> guardarUsuario() async {
    if (_documentoController.text.isEmpty ||
        _nombresController.text.isEmpty ||
        _apellidosController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Por favor completa todos los campos.")),
      );
      return;
    }

    await db.insert(
      'usuarios',
      {
        'documento': _documentoController.text,
        'nombres': _nombresController.text,
        'apellidos': _apellidosController.text,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    limpiarCampos();
    await cargarUsuarios();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("Usuario guardado correctamente.")));
  }

  /// ===============================
  /// ELIMINAR USUARIO
  /// ===============================
  Future<void> eliminarUsuario(int id) async {
    bool confirmar = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Eliminar usuario"),
        content: Text("¿Estás seguro de eliminar este usuario?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancelar")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: Text("Eliminar")),
        ],
      ),
    );

    if (confirmar) {
      await db.delete('usuarios', where: 'id = ?', whereArgs: [id]);
      await cargarUsuarios();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Usuario eliminado correctamente.")));
    }
  }

  /// ===============================
  /// EDITAR USUARIO
  /// ===============================
  Future<void> editarUsuario(Map<String, dynamic> usuario) async {
    _documentoController.text = usuario['documento'];
    _nombresController.text = usuario['nombres'];
    _apellidosController.text = usuario['apellidos'];

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Editar usuario"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _documentoController, decoration: InputDecoration(labelText: 'Documento')),
            TextField(controller: _nombresController, decoration: InputDecoration(labelText: 'Nombres')),
            TextField(controller: _apellidosController, decoration: InputDecoration(labelText: 'Apellidos')),
          ],
        ),
        actions: [
          TextButton(onPressed: () { limpiarCampos(); Navigator.pop(context); }, child: Text("Cancelar")),
          ElevatedButton(
            onPressed: () async {
              await db.update(
                'usuarios',
                {
                  'documento': _documentoController.text,
                  'nombres': _nombresController.text,
                  'apellidos': _apellidosController.text,
                },
                where: 'id = ?',
                whereArgs: [usuario['id']],
              );
              Navigator.pop(context);
              limpiarCampos();
              await cargarUsuarios();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Usuario modificado correctamente.")),
              );
            },
            child: Text("Guardar cambios"),
          ),
        ],
      ),
    );
  }

  /// ===============================
  /// LIMPIAR CAMPOS
  /// ===============================
  void limpiarCampos() {
    _documentoController.clear();
    _nombresController.clear();
    _apellidosController.clear();
  }

  /// ===============================
  /// CONSULTAR USUARIO
  /// ===============================
  void consultarUsuario() {
    if (_documentoController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Ingresa el documento a buscar.")));
      return;
    }
    final usuario = _usuarios.firstWhere(
        (u) => u['documento'] == _documentoController.text,
        orElse: () => {});
    if (usuario.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Usuario no encontrado.")));
    } else {
      _nombresController.text = usuario['nombres'];
      _apellidosController.text = usuario['apellidos'];
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Usuario encontrado")));
    }
  }

  /// ===============================
  /// WIDGET PRINCIPAL
  /// ===============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Gestión de Datos Personales'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// --- BLOQUE FORMULARIO ---
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text("Formulario de Usuario",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    TextField(controller: _documentoController, decoration: InputDecoration(labelText: 'Documento')),
                    TextField(controller: _nombresController, decoration: InputDecoration(labelText: 'Nombres')),
                    TextField(controller: _apellidosController, decoration: InputDecoration(labelText: 'Apellidos')),
                    SizedBox(height: 15),

                    /// --- BLOQUE BOTONES PRINCIPALES ---
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          icon: Icon(Icons.save),
                          label: Text("Guardar"),
                          onPressed: guardarUsuario,
                        ),
                        ElevatedButton.icon(
                          icon: Icon(Icons.search),
                          label: Text("Consultar"),
                          onPressed: consultarUsuario,
                        ),
                        ElevatedButton.icon(
                          icon: Icon(Icons.edit),
                          label: Text("Modificar"),
                          onPressed: () {
                            if (_documentoController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Ingresa el documento a modificar.")));
                              return;
                            }
                            final usuario = _usuarios.firstWhere(
                                (u) => u['documento'] == _documentoController.text,
                                orElse: () => {});
                            if (usuario.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Usuario no encontrado.")));
                            } else {
                              editarUsuario(usuario);
                            }
                          },
                        ),
                        ElevatedButton.icon(
                          icon: Icon(Icons.list),
                          label: Text("Lista"),
                          onPressed: () {
                            setState(() {
                              mostrarLista = !mostrarLista;
                            });
                            cargarUsuarios();
                          },
                        ),
                        ElevatedButton.icon(
                          icon: Icon(Icons.delete),
                          label: Text("Eliminar"),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () {
                            if (_documentoController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Ingresa el documento a eliminar.")));
                              return;
                            }
                            final usuario = _usuarios.firstWhere(
                                (u) => u['documento'] == _documentoController.text,
                                orElse: () => {});
                            if (usuario.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Usuario no encontrado.")));
                            } else {
                              eliminarUsuario(usuario['id']);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            /// --- BLOQUE LISTA DE USUARIOS ---
            if (mostrarLista)
              Expanded(
                child: _usuarios.isEmpty
                    ? Center(child: Text("No hay usuarios registrados."))
                    : ListView.builder(
                        itemCount: _usuarios.length,
                        itemBuilder: (context, index) {
                          final usuario = _usuarios[index];
                          return Card(
                            child: ListTile(
                              title: Text(
                                "${usuario['nombres']} ${usuario['apellidos']}",
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: Text("Documento: ${usuario['documento']}"),
                            ),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }
}