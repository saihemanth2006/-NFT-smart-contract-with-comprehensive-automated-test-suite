FROM node:18.19-alpine

WORKDIR /app

# Install build tools required by Hardhat (native deps)
RUN apk add --no-cache python3 make g++ git

# Install dependencies first for better layer caching
COPY package*.json ./
RUN npm install

# Copy project files
COPY . .

# Compile contracts
RUN npx hardhat compile

# Default command runs tests
CMD ["npx", "hardhat", "test"]
