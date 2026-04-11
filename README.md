# kakitravel

MAD Assignment

## Getting Started

BEFORE DOING ANYTHING: you will see a lot of errors. RUN TERMINAL flutter pub add 
- this is to add all dependencies/packages needed 

TO CHANGE TO ADMIN/USER: at main.dart file, change AdminApp() / UserApp()
Admin -> use web browser to opem 
User -> use phone 

1. I've set multiple themes at the app_theme file, so you guys can just use them in general by:
    - Theme.of(context).colorScheme.xxx for Colors
    - Theme.of(context).textTheme.xxx for TextStyles
2. At tests.dart have multiple examples of implementation, you guys can refer/copy them to use, i will update it periodically whenever i think of it 
3. if got any code you guys think can be reused but i did not implement, tell me so i will add 
4. Each of your interface should be done in your respective folders such as, if you are in charge of users, anything USER RELATED will be in the features/users file
5. app_router.dart is a file to handle all navigation between different pages. 
6. main.dart should be kept simple and probably not need to add any code. 
7. remember separate different files by different pages. such as for users: user main page, user edit preferences page, user settings page and so on