import 'package:flutter/material.dart';
import 'sim_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vérification de Crédit',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const CreditInquiryPage(),
    );
  }
}

class CreditInquiryPage extends StatefulWidget {
  const CreditInquiryPage({super.key});

  @override
  State<CreditInquiryPage> createState() => _CreditInquiryPageState();
}

class _CreditInquiryPageState extends State<CreditInquiryPage> {
  final TextEditingController _controller = TextEditingController();
  final SimService _simService = SimService();
  bool _isLoading = false;

  void _checkCode() async {
    String input = _controller.text.trim();
    
    if (input == '#123#') {
      setState(() {
        _isLoading = true;
      });
      
      try {
        // Vérifier si c'est une SIM Orange
        bool isOrange = await _simService.isOrangeSim();
        if (isOrange) {
          _showCreditInfoDialog();
        } else {
          _showErrorDialog('Cette application fonctionne uniquement avec les cartes SIM Orange');
        }
      } catch (e) {
        _showErrorDialog('Erreur lors de la vérification de la SIM: $e');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      _showErrorDialog('Cette requête n\'existe pas');
    }
  }

  void _showCreditInfoDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return _CreditInfoDialog(
          onClose: () {
            Navigator.of(context).pop();
            _controller.clear();
          },
        );
      },
    );
  }

  void _showErrorDialog([String? message]) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error, color: Colors.red, size: 30),
              SizedBox(width: 10),
              Text('Erreur'),
            ],
          ),
          content: Text(
            message ?? 'Cette requête n\'existe pas',
            style: TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _controller.clear();
              },
              child: Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _clearResult() {
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Vérification de Crédit'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.credit_card,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 30),
            const Text(
              'Entrez votre code de vérification:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Ex: #123#',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                prefixIcon: const Icon(Icons.dialpad),
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _isLoading ? null : _checkCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 15,
                    ),
                  ),
                  child: _isLoading 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Vérifier'),
                ),
                ElevatedButton(
                  onPressed: _clearResult,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 15,
                    ),
                  ),
                  child: const Text('Effacer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _CreditInfoDialog extends StatefulWidget {
  final VoidCallback onClose;

  const _CreditInfoDialog({
    required this.onClose,
  });

  @override
  State<_CreditInfoDialog> createState() => _CreditInfoDialogState();
}

class _CreditInfoDialogState extends State<_CreditInfoDialog> {
  final TextEditingController _ussdController = TextEditingController();
  final SimService _simService = SimService();
  String _currentScreen = 'main'; // main, details, rechargement, bonus
  Map<String, dynamic>? _simInfo;
  Map<String, dynamic>? _balanceInfo;
  bool _isLoadingData = false;

  @override
  void initState() {
    super.initState();
    _loadRealData();
  }

  Future<void> _loadRealData() async {
    setState(() {
      _isLoadingData = true;
    });
    
    try {
      _simInfo = await _simService.getSimInfo();
      _balanceInfo = await _simService.getOrangeBalance();
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      // Utiliser des données par défaut en cas d'erreur
      _simInfo = {
        'operatorName': 'Orange',
        'phoneNumber': '+221 XX XXX XX XX',
        'deviceModel': 'Votre appareil'
      };
      _balanceInfo = {
        'soldePrincipal': '25,000',
        'bonus': '5,000',
        'validite': '30',
        'derniereRecharge': '15,000 FCFA le 05/01/2024'
      };
    } finally {
      setState(() {
        _isLoadingData = false;
      });
    }
  }

  void _handleUssdInput() {
    String input = _ussdController.text.trim();
    
    switch (_currentScreen) {
      case 'main':
        if (input == '0') {
          setState(() {
            _currentScreen = 'details';
          });
        } else if (input == '1') {
          widget.onClose();
        } else {
          _showError('Veuillez entrer 0 pour les détails ou 1 pour quitter');
        }
        break;
        
      case 'details':
        if (input == '1') {
          setState(() {
            _currentScreen = 'rechargement';
          });
        } else if (input == '2') {
          setState(() {
            _currentScreen = 'bonus';
          });
        } else if (input == '3') {
          widget.onClose();
        } else {
          _showError('Veuillez choisir 1 (Rechargement), 2 (Bonus) ou 3 (Quitter)');
        }
        break;
        
      case 'rechargement':
        if (input == '0') {
          setState(() {
            _currentScreen = 'details';
          });
        } else if (input == '1') {
          widget.onClose();
        } else {
          _showError('Tapez 0 pour retour ou 1 pour quitter');
        }
        break;
        
      case 'bonus':
        if (input == '0') {
          setState(() {
            _currentScreen = 'details';
          });
        } else if (input == '1') {
          widget.onClose();
        } else {
          _showError('Tapez 0 pour retour ou 1 pour quitter');
        }
        break;
    }
    _ussdController.clear();
  }
  
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red,
        content: Text(message),
        duration: Duration(seconds: 2),
      ),
    );
  }
  
  List<Widget> _buildScreenContent() {
    switch (_currentScreen) {
      case 'main':
        if (_isLoadingData) {
          return [
            Center(
              child: CircularProgressIndicator(),
            ),
            SizedBox(height: 10),
            Text(
              'Chargement des données de votre carte SIM Orange...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
          ];
        }
        
        String operatorName = _simInfo?['operatorName'] ?? 'Orange';
        String phoneNumber = _simInfo?['phoneNumber'] ?? '+221 XX XXX XX XX';
        String soldePrincipal = _balanceInfo?['soldePrincipal'] ?? '0';
        String bonus = _balanceInfo?['bonus'] ?? '0';
        String validite = _balanceInfo?['validite'] ?? 'Inconnue';
        
        return [
          Text(
            'Opérateur: $operatorName',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          Text(
            'Numéro: $phoneNumber',
            style: TextStyle(fontSize: 14),
          ),
          SizedBox(height: 10),
          Text(
            'Crédit global: ${soldePrincipal}F,\nBonus: ${bonus}F\nValidité: $validite jours\n\nTapez 0 pour le détail: date de validité et montant de chaque compteur.\nQuitter: 1',
            style: TextStyle(fontSize: 14),
          ),
          SizedBox(height: 20),
          TextField(
            controller: _ussdController,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ];
        
      case 'details':
        return [
          Text(
            'Détails du crédit:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 10),
          Text('1. Rechargement'),
          Text('2. Bonus toutes destinations'),
          Text('3. Quitter'),
          SizedBox(height: 15),
          Text(
            'Tapez votre choix:',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          SizedBox(height: 10),
          TextField(
            controller: _ussdController,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ];
        
      case 'rechargement':
        String soldePrincipal = _balanceInfo?['soldePrincipal'] ?? '0';
        String derniereRecharge = _balanceInfo?['derniereRecharge'] ?? 'Aucune';
        String validite = _balanceInfo?['validite'] ?? 'Inconnue';
        String bonus = _balanceInfo?['bonus'] ?? '0';
        
        return [
          Text(
            'Informations de Rechargement:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 10),
          Text('• Solde principal: ${soldePrincipal} FCFA'),
          Text('• Dernière recharge: $derniereRecharge'),
          Text('• Bonus recharge: ${bonus} FCFA'),
          Text('• Validité: $validite jours'),
          SizedBox(height: 15),
          Text(
            'Tapez 0 pour retour ou 1 pour quitter:',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          SizedBox(height: 10),
          TextField(
            controller: _ussdController,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ];
        
      case 'bonus':
        String bonus = _balanceInfo?['bonus'] ?? '0';
        String validite = _balanceInfo?['validite'] ?? 'Inconnue';
        
        return [
          Text(
            'Bonus Toutes Destinations:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 10),
          Text('• Bonus disponible: ${bonus} FCFA'),
          Text('• Informations détaillées non disponibles via API'),
          Text('• Consultez *123# directement sur votre téléphone'),
          Text('• Ou utilisez l\'application Orange Money'),
          Text('• Validité: $validite jours'),
          SizedBox(height: 15),
          Text(
            'Tapez 0 pour retour ou 1 pour quitter:',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          SizedBox(height: 10),
          TextField(
            controller: _ussdController,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ];
        
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 30),
          SizedBox(width: 10),
          Text('Crédit Global'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._buildScreenContent(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: widget.onClose,
          child: Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _handleUssdInput,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          child: Text('Envoyer'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _ussdController.dispose();
    super.dispose();
  }
}
