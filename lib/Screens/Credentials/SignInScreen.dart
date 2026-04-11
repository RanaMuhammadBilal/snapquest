import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/SignInProvider.dart';
import 'package:snap_quest/Screens/Credentials/ForgetPassword.dart';
import 'package:snap_quest/HomeScreen.dart';
import 'package:snap_quest/Screens/Credentials/SignUpScreen.dart';

class SignInScreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() => SignInScreenState();

}

class SignInScreenState extends State<SignInScreen>{

  @override
  void initState() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(

        statusBarIconBrightness: Brightness.dark,
        statusBarColor: Colors.transparent,
      ),
    );
    super.initState();
  }
  bool _obscurePassword = true;
  void showCupertinoMessage(BuildContext context, String title, String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text("OK"),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final signInProvider = Provider.of<SignInProvider>(context);
    final height = MediaQuery.of(context).size.height;
    return CupertinoPageScaffold(

      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,

              decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    //Deep Blue
                    Color(0xffe0c3fc),
                    Color(0xff8ec5fc),
                    // Sharp Eye Eagle
                    // Color(0xff9890e3),
                    // Color(0xffb1f4cf),
                  ])
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: height * .25,
                    width: double.infinity,
                    child: Center(
                      child: Text('Snap Quest', style: TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),),
                    ),),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
                      child: Container(
                        color: Theme.of(context).brightness == Brightness.light ? Colors.white : Colors.black,
                        width: double.infinity,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              SizedBox(height: 15,),
                              Text('Welcome Back', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),),
                              SizedBox(height: 10,),
                              Text('Enter your details below', style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),),
                              SizedBox(height: 20,),
                              SizedBox(
                                width: 300,
                                child: CupertinoTextField(
                                  placeholder: 'Email',
                                  controller: emailController,
                                  padding: const EdgeInsets.all(12),
                                  clearButtonMode: OverlayVisibilityMode.editing,
                                  keyboardType: TextInputType.emailAddress,
                                  prefix: const Padding(
                                    padding: EdgeInsets.only(left: 8),
                                    child: Icon(CupertinoIcons.mail),
                                  ),
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.systemGrey6,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              SizedBox(height: 20,),
                              SizedBox(
                                width: 300,
                                child: CupertinoTextField(
                                  controller: passwordController,
                                  placeholder: 'Password',
                                  obscureText: _obscurePassword, // hides the text
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  prefix: const Padding(
                                    padding: EdgeInsets.only(left: 8),
                                    child: Icon(CupertinoIcons.lock),
                                  ),
                                  suffix: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Icon(
                                        _obscurePassword
                                            ? CupertinoIcons.eye_slash
                                            : CupertinoIcons.eye,
                                        color: CupertinoColors.systemGrey,
                                      ),
                                    ),
                                  ),
                                  decoration: BoxDecoration(
                                    color: CupertinoColors.systemGrey6,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              SizedBox(height: 20,),
                              SizedBox(
                                width: 300,
                                child:CupertinoButton.filled(
                                  onPressed: (!signInProvider.isLoading)
                                      ? () async {
                                    await signInProvider.signIn(emailController.text.trim(), passwordController.text.trim());

                                    if (signInProvider.error == null) {
                                      showCupertinoMessage(context, "Welcome!", "Successfully Logged In");
                                      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                                        CupertinoPageRoute(builder: (context) => HomeScreen()),
                                            (route) => false, // This 'false' tells Flutter to remove EVERY previous screen
                                      );
                                    } else {
                                      showCupertinoMessage(context, "Sign In Failed", signInProvider.error!);
                                    }
                                  }
                                      : null,
                                  child: signInProvider.isLoading
                                      ? const CupertinoActivityIndicator(color: Colors.black)
                                      : const Text("Sign In"),
                                ),),
                              SizedBox(height: 20,),
                              CupertinoButton(child: Text('Forget Password?'), onPressed: (){
                                Navigator.push(context, PageRouteBuilder(transitionDuration: Duration(milliseconds: 400) ,pageBuilder: (context, animation, secondaryAnimation)=> ForgetPassword(),
                                    transitionsBuilder: (context, animation, secondaryAnimation, child){
                                      const begin = Offset(1.0, 1.0);
                                      const end = Offset.zero;
                                      var tween = Tween(begin: begin, end: end);
                                      var offSetAnimation = animation.drive(tween);
                                      return FadeTransition(opacity: animation ,child: SlideTransition(position: offSetAnimation, child: child,));

                                    }
                                ));
                              }),
                              SizedBox(height: 20,),
                              SizedBox(width: 300,child: OutlinedButton( style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10), // <-- change radius here
                              ),) ,onPressed: (){
                                Navigator.push(context, MaterialPageRoute(builder: (context)=> SignUpScreen()));
                              }, child: Text('Create new account'))),
                              SizedBox(height: 40,),
                              /*CupertinoActivityIndicator(
                                radius: 15, // Size of the spinner
                                color: CupertinoColors.activeBlue, // Color of the spinner
                              ),*/

                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),

        ],
      ),
    );
  }

}