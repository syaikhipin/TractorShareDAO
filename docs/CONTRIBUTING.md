# Contributing to TractorShare DAO

Thank you for your interest in contributing to TractorShare DAO! As an NGI TRUSTCHAIN project, we welcome contributions from the broader Web3 and cooperative communities.

## Code of Conduct

We are committed to providing a welcoming and inclusive environment. All contributors are expected to:

- Be respectful and considerate
- Welcome newcomers and help them get started
- Focus on what is best for the community and project
- Show empathy towards other community members

## How to Contribute

### Reporting Bugs

If you find a bug, please open an issue with:

1. **Clear title** describing the issue
2. **Steps to reproduce** the problem
3. **Expected behavior** vs actual behavior
4. **Environment details** (OS, Node version, network, etc.)
5. **Screenshots** if applicable

### Suggesting Enhancements

We welcome enhancement proposals! Please:

1. Check existing issues to avoid duplicates
2. Clearly describe the enhancement and its benefits
3. Explain how it aligns with TractorShare's goals
4. Provide examples or mockups if applicable

### Pull Requests

1. **Fork the repository** and create a new branch
   ```bash
   git checkout -b feature/amazing-feature
   ```

2. **Make your changes** following our coding standards

3. **Write tests** for new functionality

4. **Update documentation** if needed

5. **Commit your changes** with clear messages
   ```bash
   git commit -m "Add amazing feature"
   ```

6. **Push to your fork**
   ```bash
   git push origin feature/amazing-feature
   ```

7. **Open a Pull Request** with:
   - Clear description of changes
   - Link to related issues
   - Screenshots/examples if applicable

## Development Setup

```bash
# Clone the repository
git clone https://github.com/tractorshare/dao.git
cd dao

# Install dependencies
npm install
cd frontend && npm install && cd ..
cd backend && npm install && cd ..

# Setup environment
cp .env.example .env
# Edit .env with your settings

# Run tests
npm test

# Start local development
npx hardhat node  # Terminal 1
npm run deploy:local  # Terminal 2
cd backend && npm run dev  # Terminal 3
cd frontend && npm run dev  # Terminal 4
```

## Coding Standards

### Smart Contracts (Solidity)

- Follow [Solidity Style Guide](https://docs.soliditylang.org/en/latest/style-guide.html)
- Use OpenZeppelin contracts when possible
- Include NatSpec comments for all public functions
- Write comprehensive tests (aim for >85% coverage)
- Use descriptive variable and function names

Example:
```solidity
/**
 * @notice Check out an asset
 * @param assetId Asset identifier
 * @param user User address
 */
function checkOutAsset(uint256 assetId, address user)
    external
    override
    nonReentrant
    onlyRole(NFC_GATEWAY_ROLE)
{
    // Implementation
}
```

### JavaScript/TypeScript

- Use ES6+ features
- Follow ESLint configuration
- Write JSDoc comments for functions
- Use meaningful variable names
- Prefer `const` over `let`, avoid `var`

Example:
```javascript
/**
 * Handle NFC check-out event
 * @param {Object} data - Event data
 * @param {string} data.assetId - Asset ID
 * @param {string} data.userAddress - User address
 */
async function handleCheckOut({ assetId, userAddress }) {
  // Implementation
}
```

### React/Next.js

- Use functional components with hooks
- Follow React best practices
- Use TypeScript for type safety
- Keep components small and focused
- Write accessible JSX

Example:
```typescript
interface AssetCardProps {
  asset: Asset;
  onBook: (id: string) => void;
}

export const AssetCard: React.FC<AssetCardProps> = ({ asset, onBook }) => {
  // Implementation
};
```

## Testing

### Smart Contract Tests

```bash
# Run all tests
npm test

# Run specific test file
npx hardhat test test/TractorShareDAO.test.js

# Run with coverage
npm run test:coverage
```

### Backend Tests

```bash
cd backend
npm test
```

### Frontend Tests

```bash
cd frontend
npm test
```

## Documentation

- Update README.md for significant changes
- Add/update JSDoc/NatSpec comments
- Update architecture docs if needed
- Include examples for new features

## TRUSTCHAIN Integration

If your contribution involves integration with other TRUSTCHAIN projects:

1. Document the integration in `TRUSTCHAIN_INTEGRATION.md`
2. Add compatibility tests
3. Update the adapter registry
4. Follow TRUSTCHAIN standards and patterns

## Security

### Reporting Security Issues

**DO NOT** create public issues for security vulnerabilities.

Instead, email: security@tractorshare.io

Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

### Security Best Practices

- Never commit private keys or secrets
- Use `.env` files for sensitive data
- Follow the principle of least privilege
- Validate all user inputs
- Use reentrancy guards for external calls
- Keep dependencies up to date

## Git Commit Messages

Follow the [Conventional Commits](https://www.conventionalcommits.org/) specification:

- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation changes
- `style:` Code style changes (formatting)
- `refactor:` Code refactoring
- `test:` Adding or updating tests
- `chore:` Maintenance tasks

Examples:
```
feat: add multi-domain asset registration
fix: resolve billing calculation overflow
docs: update deployment guide
test: add integration tests for X402 payment
```

## License

By contributing to TractorShare DAO, you agree that your contributions will be licensed under the MIT License.

## Questions?

- **General Questions**: Open a GitHub Discussion
- **Bug Reports**: Open an Issue
- **Security**: Email security@tractorshare.io
- **TRUSTCHAIN**: Join the TRUSTCHAIN Discord

## Recognition

Contributors will be:
- Listed in the project's contributors file
- Acknowledged in release notes for significant contributions
- Invited to join the core team for sustained contributions

Thank you for helping make TractorShare DAO better! 🌾🚜
