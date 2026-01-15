import 'package:flutter/material.dart';
import 'package:quiz_app/home_screen.dart';
import 'package:quiz_app/profile.dart';
import 'package:quiz_app/questions_screen.dart';
import 'package:quiz_app/result_screen.dart';
import 'package:quiz_app/services/question_api_service.dart';
import 'package:quiz_app/models/quiz_question.dart';
import 'package:quiz_app/models/user_answer.dart';

class Quiz extends StatefulWidget {
  @override
  State<Quiz> createState() {
    return _QuizState();
  }
}

class _QuizState extends State<Quiz> {
  var activeScreen = 'start-screen';
  List<UserAnswer> selectedAnswers = [];
  List<QuizQuestion> questions = [];
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  Future<void> chooseAnswer(int questionId, String answer) async {
    selectedAnswers.add(UserAnswer(questionId: questionId, answer: answer));

    if (selectedAnswers.length == questions.length) {
      // Submit answers before showing result screen
      setState(() {
        isSubmitting = true;
      });

      try {
        final apiService = QuestionApiService();
        final answersJson = selectedAnswers.map((a) => a.toJson()).toList();
        final response = await apiService.submitAnswers(answersJson);

        // Print response to terminal on success
        print('Submission successful: $response');
      } catch (e) {
        // Log error but continue to result screen
        print('Failed to submit answers: $e');
        print('Continuing to result screen with local data');
      } finally {
        // Always show result screen regardless of submission result
        setState(() {
          activeScreen = 'result-screen';
          isSubmitting = false;
        });
      }
    }
  }

  Future<void> switchScreen() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final apiService = QuestionApiService();
      final fetchedQuestions = await apiService.fetchQuestions();

      setState(() {
        questions = fetchedQuestions;
        activeScreen = 'question-screen';
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to fetch questions $e';
        isLoading = false;
      });
    }
  }

  Future<void> restartQuiz() async {
    setState(() {
      selectedAnswers = [];
      isLoading = true;
      activeScreen = 'questions-screen';
    });

    try {
      final apiService = QuestionApiService();
      final fetchedQuestions = await apiService.fetchQuestions();

      setState(() {
        questions = fetchedQuestions;
        activeScreen = 'questions-screen';
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to fetch questions $e';
        isLoading = false;
      });
    }
  }

  void profileScreen() {
    setState(() {
      selectedAnswers = [];
      activeScreen = 'profile-screen';
    });
  }

  @override
  Widget build(context) {
    Widget screenWidget;
    if (isLoading || isSubmitting) {
      final loadingText = isSubmitting
          ? 'Submitting answers...'
          : 'Loading questions...';

      screenWidget = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 20),
            Text(loadingText, style: const TextStyle(color: Colors.white)),
          ],
        ), // Column
      ); // Center
    } else if (errorMessage != null) {
      screenWidget = Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ), // Text
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    errorMessage = null;
                  });
                },
                child: const Text('Back'),
              ), // ElevatedButton
            ],
          ), // Column
        ), // Padding
      ); // Center
    } else {
      screenWidget = HomeScreen(
        startQuiz: switchScreen,
        Profile: profileScreen,
      );
    }

    if (activeScreen == 'question-screen') {
      screenWidget = QuizScreen(
        onSelectAnswer: chooseAnswer,
        questions: questions,
      );
    }

    if (activeScreen == 'result-screen') {
      screenWidget = ResultScreen(
        chosenAnswers: selectedAnswers,
        onRestart: restartQuiz,
        questions: questions,
      );
    }

    if (activeScreen == 'profile-screen') {
      screenWidget = const Profile();
    }

    return MaterialApp(
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple, Colors.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ), // LinearGradient
          ), // BoxDecoration
          child: screenWidget,
        ), // Container
      ), // Scaffold
    ); // MaterialApp
  }
}
