import React, {useState} from 'react';
import {Pressable, ScrollView, StatusBar, StyleSheet, Text, View} from 'react-native';
import {SafeAreaProvider, SafeAreaView} from 'react-native-safe-area-context';

const TEST_MESSAGE = 'Mobile Logging PoC - Test Error';
const EMPTY_MESSAGE = 'No error generated yet.';

function App() {
  const [errorCount, setErrorCount] = useState(0);
  const [lastMessage, setLastMessage] = useState(EMPTY_MESSAGE);

  const generateTestError = () => {
    try {
      throw new Error(TEST_MESSAGE);
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : TEST_MESSAGE;
      // Baseline hook: replace/augment with the native SDK bridge later.
      // Use console.log to avoid opening the development LogBox.
      console.log('[ERROR] MobileLoggingPoC:', message);
      setErrorCount(count => count + 1);
      setLastMessage(message);
    }
  };

  const reset = () => {
    setErrorCount(0);
    setLastMessage(EMPTY_MESSAGE);
  };

  return (
    <SafeAreaProvider>
      <StatusBar barStyle="dark-content" />
      <SafeAreaView style={styles.screen}>
        <ScrollView contentContainerStyle={styles.content}>
          <Text accessibilityRole="header" style={styles.title}>Mobile Logging PoC</Text>
          <Text style={styles.subtitle}>React Native · TypeScript</Text>
          <View style={styles.card}>
            <Text style={styles.cardTitle}>Local baseline</Text>
            <Text style={styles.label}>Errors generated</Text>
            <Text style={styles.count}>{errorCount}</Text>
            <View style={styles.divider} />
            <Text style={styles.label}>Last event</Text>
            <Text style={styles.body}>{lastMessage}</Text>
          </View>
          <Pressable accessibilityRole="button" testID="generate_test_error"
            onPress={generateTestError} style={({pressed}) => [styles.primary, pressed && styles.pressed]}>
            <Text style={styles.primaryText}>Generate test error</Text>
          </Pressable>
          <Pressable accessibilityRole="button" testID="reset" onPress={reset}
            style={({pressed}) => [styles.secondary, pressed && styles.pressed]}>
            <Text style={styles.secondaryText}>Reset</Text>
          </Pressable>
          <Text style={styles.note}>Synthetic data only. Local console output; no SDK or network connection.</Text>
        </ScrollView>
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  screen: {flex: 1, backgroundColor: '#F6F8FB'},
  content: {padding: 24, gap: 20, width: '100%', maxWidth: 600, alignSelf: 'center'},
  title: {fontSize: 30, fontWeight: '700', color: '#172337'},
  subtitle: {fontSize: 15, color: '#516176'},
  card: {padding: 18, borderRadius: 14, backgroundColor: '#FFFFFF', gap: 12},
  cardTitle: {fontSize: 18, fontWeight: '600', color: '#172337'},
  label: {fontSize: 14, color: '#516176'},
  count: {fontSize: 38, fontWeight: '700', color: '#172337'},
  divider: {height: StyleSheet.hairlineWidth, backgroundColor: '#D6DEE8'},
  body: {fontSize: 16, color: '#172337'},
  primary: {padding: 15, borderRadius: 10, alignItems: 'center', backgroundColor: '#136C68'},
  primaryText: {color: '#FFFFFF', fontSize: 16, fontWeight: '600'},
  secondary: {padding: 14, borderRadius: 10, borderWidth: 1, borderColor: '#136C68', alignItems: 'center'},
  secondaryText: {fontSize: 16, color: '#136C68', fontWeight: '600'},
  pressed: {opacity: 0.75},
  note: {fontSize: 13, lineHeight: 19, color: '#516176'},
});

export default App;
