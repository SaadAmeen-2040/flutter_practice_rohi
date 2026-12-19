import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

class PostModel {
  final int userId;
  final int id;
  final String title;
  final String body;

  const PostModel({
    required this.userId,
    required this.id,
    required this.title,
    required this.body,
  });
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: MyHome(),
    );
  }
}

class MyHome extends StatefulWidget {
  const MyHome({super.key});

  @override
  State<MyHome> createState() => _MyHomeState();
}

class _MyHomeState extends State<MyHome> {
String link ="https://jsonplaceholder.typicode.com/posts";
bool loading= false;
List<PostModel> postList=[];


void getData() async {
postList.clear();
  try{
    setState(() {
      loading = true;
    });
    final response=await http.get(Uri.parse(link));

    var data= jsonDecode(response.body);
    for(var a in data){
      PostModel postModel = new PostModel(
        userId: a['userId'],
        id: a['id'],
        title: a['title'],
        body: a['body'],
      );
      postList.add(postModel);

    }

  }
  catch(e){
    print(e);
  } finally{
    setState(() {
      loading = false;
    });
  }
}    @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Home'),
      ),
      body: loading? CircularProgressIndicator(): Column(
        children: [
          Center(
          child:  ElevatedButton(onPressed: getData, child: Text("API Button")) ,
              ),
          Expanded(
            child: ListView(
              children: [
                for(var b in postList)
                     ListTile(
                      title: Text(b.title, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),),
                      subtitle: Text(b.body),
                  )
            
              ],
            ),
          )
        ],
      ));
  }
}