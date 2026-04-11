import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ForgetPassword extends StatefulWidget{
  const ForgetPassword({super.key});
  @override
  State<StatefulWidget> createState() => ForgetPasswordState();

}

class ForgetPasswordState extends State<ForgetPassword>{
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    return Scaffold(
      body: Column(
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
                              Text('Forget Password?', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),),
                              SizedBox(height: 10,),
                              Text('Enter your email and reset your password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),),
                              SizedBox(height: 20,),
                              SizedBox(
                                width: 300,
                                child: CupertinoTextField(
                                  placeholder: 'Email',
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
                                child: CupertinoButton.filled(child: Text('Reset Password'), onPressed: (){}),
                              ),
                              SizedBox(height: 40,),
                              CupertinoActivityIndicator(
                                radius: 15, // Size of the spinner
                                color: CupertinoColors.activeBlue, // Color of the spinner
                              ),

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